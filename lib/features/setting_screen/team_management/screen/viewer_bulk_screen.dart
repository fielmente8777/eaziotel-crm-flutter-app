// ============================================================
// MAKE SEVERAL VIEW-ONLY LOGINS  (web: BulkAddViewersDialog.jsx)
// One card per person (Login ID, name, password). "Paste emails" fills
// the rows from a list. gian-new checks every row first; when any has a
// problem nothing is made. Made logins + passwords are shown once.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/team_viewers_controller.dart';
import '../models/team_viewer.dart';
import 'viewer_form_screen.dart';
import 'widgets/team_ui.dart';
import 'widgets/viewer_widgets.dart';

class _Row {
  _Row([ViewerRow? from])
    : loginId = TextEditingController(text: from?.loginId),
      name = TextEditingController(text: from?.name),
      password = TextEditingController(text: from?.password);

  final key = UniqueKey();
  final TextEditingController loginId;
  final TextEditingController name;
  final TextEditingController password;
  Map<String, String> problems = {};

  ViewerRow get value => ViewerRow(
    loginId: loginId.text,
    name: name.text,
    password: password.text,
  );

  bool get isBlank => value.isBlank;

  void dispose() {
    loginId.dispose();
    name.dispose();
    password.dispose();
  }
}

class ViewerBulkScreen extends StatefulWidget {
  const ViewerBulkScreen({super.key});

  @override
  State<ViewerBulkScreen> createState() => _ViewerBulkScreenState();
}

class _ViewerBulkScreenState extends State<ViewerBulkScreen> {
  final c = Get.find<TeamViewersController>();
  late final List<_Row> _rows = [_Row(), _Row()];
  final _made = <({String name, String loginId, String password})>[];
  bool _limit = false;
  ViewerAccess _access = ViewerAccess.all;

  late final int _room = c.room;

  List<_Row> get _filled => _rows.where((r) => !r.isBlank).toList();
  bool get _tooMany => _filled.length > _room;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  // ============================================================
  // ROWS
  // ============================================================

  void _addRow() {
    if (_rows.length >= kMaxViewers) return;
    setState(() => _rows.add(_Row()));
  }

  void _removeRow(_Row row) {
    if (_rows.length == 1) return;
    setState(() => _rows.remove(row));
    row.dispose();
  }

  void _makePasswords() {
    setState(() {
      for (final r in _rows) {
        if (!r.isBlank && r.password.text.isEmpty) {
          r.password.text = makeViewerPassword();
        }
      }
    });
  }

  Future<void> _paste() async {
    final text = await showTeamSheet<String>(
      context,
      title: 'Paste emails',
      subtitle:
          'One person per line: their email (or name.hotel), and if you like '
          'a name and a password after a comma. Cells copied from Excel or '
          'Google Sheets work too.',
      builder: (sheet) => const _PasteBody(),
    );
    if (text == null) return;
    final parsed = parseViewerRows(text);
    if (parsed.isEmpty) {
      AppSnackbar.error('No login IDs found in that text');
      return;
    }
    setState(() {
      // fill the empty rows first, then add new ones
      var i = 0;
      for (final r in _rows) {
        if (i >= parsed.length) break;
        if (r.isBlank) {
          r.loginId.text = parsed[i].loginId;
          r.name.text = parsed[i].name;
          r.password.text = parsed[i].password;
          i++;
        }
      }
      while (i < parsed.length && _rows.length < kMaxViewers) {
        _rows.add(_Row(parsed[i++]));
      }
    });
    AppSnackbar.success(
      'Filled ${parsed.length} row${parsed.length == 1 ? '' : 's'}',
    );
  }

  // ============================================================
  // CHECK / MAKE
  // ============================================================

  /// What the phone can tell before asking gian-new
  bool _checkHere() {
    final seen = <String, int>{};
    var bad = 0;
    final filled = _filled;
    for (var i = 0; i < filled.length; i++) {
      final r = filled[i];
      final id = r.loginId.text.trim().toLowerCase();
      final issue = <String, String>{};
      if (id.isEmpty) {
        issue['loginId'] = 'Type a login ID';
      } else if (viewerLoginIdProblem(id) != null) {
        issue['loginId'] = viewerLoginIdProblem(id)!;
      } else if (seen.containsKey(id)) {
        issue['loginId'] = 'Same login ID as row ${seen[id]! + 1}';
      } else {
        seen[id] = i;
      }
      final pw = r.password.text;
      if (pw.isNotEmpty && pw.length < kViewerPasswordMin) {
        issue['password'] = 'At least $kViewerPasswordMin characters';
      }
      r.problems = issue;
      if (issue.isNotEmpty) bad++;
    }
    setState(() {});
    if (bad > 0) {
      AppSnackbar.error(
        '$bad row${bad == 1 ? '' : 's'} need a fix',
        message: 'Nothing was made.',
      );
    }
    return bad == 0;
  }

  Future<void> _submit({required bool checkOnly}) async {
    FocusScope.of(context).unfocus();
    if (!_checkHere()) return;
    final filled = _filled;
    final result = await c.addMany(
      [for (final r in filled) r.value],
      access: _limit ? _access : null,
      checkOnly: checkOnly,
    );
    if (result == null || !mounted) return;

    setState(() {
      for (var i = 0; i < filled.length; i++) {
        final problem = result.problems[i] ?? result.failed[i];
        filled[i].problems = problem == null ? {} : {'loginId': problem};
      }
    });

    if (result.rejected) {
      AppSnackbar.error(
        '${result.problems.length} row(s) need a fix',
        message: 'Nothing was made.',
      );
      return;
    }
    if (checkOnly) {
      AppSnackbar.success('All ${filled.length} rows look good');
      return;
    }

    final createdRows = <_Row>{};
    for (final made in result.created) {
      if (made.row < 0 || made.row >= filled.length) continue;
      final row = filled[made.row];
      createdRows.add(row);
      _made.add((
        name: made.login.viewer.name,
        loginId: made.login.viewer.loginId,
        // a typed password is only on this phone; a made one is in the answer
        password: made.login.password ?? row.password.text,
      ));
    }
    setState(() {
      for (final r in createdRows) {
        _rows.remove(r);
        r.dispose();
      }
      if (_rows.isEmpty) _rows.add(_Row());
    });
    final failed = result.failed.length;
    final n = result.created.length;
    if (failed > 0) {
      AppSnackbar.error(
        'Made $n login${n == 1 ? '' : 's'}',
        message: '$failed could not be made',
      );
    } else {
      AppSnackbar.success('Made $n view-only login${n == 1 ? '' : 's'}');
    }
  }

  void _copyMade() {
    final lines = [
      'Sign in at ${BaseUrl.dashboardSite}',
      'Name\tLogin ID\tPassword',
      for (final m in _made) '${m.name}\t${m.loginId}\t${m.password}',
    ];
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    HapticFeedback.lightImpact();
    AppSnackbar.success('Logins copied');
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final page = c.page.value;
    final filled = _filled.length;
    final done = _made.isNotEmpty && filled == 0;

    return PopScope(
      canPop: _made.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirmTeamAction(
          context,
          title: 'Copied the passwords?',
          message:
              'The passwords of the logins just made are not shown again '
              'after you leave this page.',
          confirm: 'Leave',
          danger: false,
        );
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: p.isDark
            ? TAppColors.darkBackground
            : TAppColors.lightBackground,
        appBar: AppBar(title: const Text('Make several logins')),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Text(
                      'One card per person. The Login ID can be their email '
                      '(name@company.com) or a short ID such as '
                      'spectra.yourhotel. Every row is checked before '
                      'anything is made.',
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Paste emails',
                            icon: Icons.content_paste_rounded,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.tonal,
                            onPressed: _paste,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            label: 'Make passwords',
                            icon: Icons.key_rounded,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.tonal,
                            onPressed: _makePasswords,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$filled of $_room ${_room == 1 ? 'login' : 'logins'} '
                      'left for this account',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _tooMany ? TeamColors.danger : p.subText,
                        fontSize: 12,
                        fontWeight: _tooMany ? FontWeight.w600 : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_made.isNotEmpty) ...[
                      _MadeCard(made: _made, onCopy: _copyMade),
                      const SizedBox(height: 14),
                    ],
                    for (var i = 0; i < _rows.length; i++)
                      Padding(
                        key: _rows[i].key,
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RowCard(
                          index: i,
                          row: _rows[i],
                          canRemove: _rows.length > 1,
                          onChanged: () =>
                              setState(() => _rows[i].problems = {}),
                          onRemove: () => _removeRow(_rows[i]),
                          onPassword: () => setState(
                            () => _rows[i].password.text = makeViewerPassword(),
                          ),
                        ),
                      ),
                    AppButton(
                      label: 'Add a row',
                      icon: Icons.add_rounded,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.text,
                      onPressed: _rows.length >= kMaxViewers ? null : _addRow,
                    ),
                    const SizedBox(height: 12),
                    TeamCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TeamCheckTile(
                            value: _limit,
                            title: 'Limit what they can see',
                            hint: _limit
                                ? 'Same for everyone here.'
                                : 'Off: every property and area (except '
                                      'Team management).',
                            onChanged: (v) => setState(() => _limit = v),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: kEaseOut,
                            child: _limit
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: ViewerAccessPicker(
                                      value: _access,
                                      properties: page.properties,
                                      areas: page.areas,
                                      onChanged: (a) =>
                                          setState(() => _access = a),
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TeamBottomBar(
                child: done
                    ? AppButton(
                        label: 'Done',
                        expand: true,
                        onPressed: () => Navigator.pop(context),
                      )
                    : Obx(() {
                        final busy = c.isSaving.value;
                        final can =
                            filled > 0 &&
                            !_tooMany &&
                            (!_limit || _access.isComplete);
                        return Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'Check',
                                icon: Icons.fact_check_outlined,
                                variant: AppButtonVariant.secondary,
                                onPressed: filled == 0 || busy
                                    ? null
                                    : () => _submit(checkOnly: true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: AppButton(
                                label: filled == 1
                                    ? 'Make 1 login'
                                    : 'Make ${filled == 0 ? '' : '$filled '}logins',
                                icon: Icons.visibility_rounded,
                                loading: busy,
                                onPressed: can
                                    ? () => _submit(checkOnly: false)
                                    : null,
                              ),
                            ),
                          ],
                        );
                      }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.index,
    required this.row,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
    required this.onPassword,
  });

  final int index;
  final _Row row;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback onPassword;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final bad = row.problems.isNotEmpty;

    return TeamCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 14),
      borderColor: bad ? TeamColors.danger : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (bad ? TeamColors.danger : p.primary).withValues(
                    alpha: .12,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: bad
                    ? const Icon(
                        Icons.priority_high_rounded,
                        size: 15,
                        color: TeamColors.danger,
                      )
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: p.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Person ${index + 1}',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                color: TeamColors.danger,
                size: 36,
                onPressed: canRemove ? onRemove : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(
              children: [
                TeamField(
                  label: 'Login ID',
                  controller: row.loginId,
                  keyboard: TextInputType.emailAddress,
                  mono: true,
                  maxLength: kViewerLoginIdMax,
                  hint: 'name@company.com',
                  error: row.problems['loginId'],
                  onChanged: (_) => onChanged(),
                ),
                const SizedBox(height: 10),
                TeamField(
                  label: 'Name (optional)',
                  controller: row.name,
                  capitalize: true,
                  maxLength: 60,
                  hint: row.loginId.text.trim().isNotEmpty
                      ? viewerNameFor(row.loginId.text)
                      : 'Made from the login ID',
                ),
                const SizedBox(height: 10),
                TeamField(
                  label: 'Password (optional)',
                  controller: row.password,
                  mono: true,
                  maxLength: 100,
                  hint: 'Left empty: one is made',
                  error: row.problems['password'],
                  onChanged: (_) => onChanged(),
                  suffix: AppIconButton(
                    icon: Icons.autorenew_rounded,
                    size: 36,
                    tooltip: 'Make a password',
                    onPressed: onPassword,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MadeCard extends StatelessWidget {
  const _MadeCard({required this.made, required this.onCopy});
  final List<({String name, String loginId, String password})> made;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const green = Color(0xFF10B981);
    return TeamCard(
      borderColor: green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: green, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${made.length} view-only '
                  '${made.length == 1 ? 'login' : 'logins'} made',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Eazotel sends nothing to these emails. Copy the logins now and '
            'share them yourself: the passwords are not shown again after you '
            'leave. They sign in at ${BaseUrl.dashboardSite}.',
            style: TextStyle(color: p.subText, fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 10),
          for (final m in made)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          m.loginId,
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  SelectableText(
                    m.password,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Copy logins',
            icon: Icons.copy_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.tonal,
            color: green,
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

class _PasteBody extends StatefulWidget {
  const _PasteBody();

  @override
  State<_PasteBody> createState() => _PasteBodyState();
}

class _PasteBodyState extends State<_PasteBody> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _fromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.trim().isEmpty) return;
    setState(() => _text.text = text);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TeamField(
            label: 'Emails',
            controller: _text,
            mono: true,
            maxLines: 7,
            keyboard: TextInputType.multiline,
            hint: 'ashoo@agency.com\nnavneet@agency.com',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'From clipboard',
                  icon: Icons.content_paste_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: _fromClipboard,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Fill rows',
                  icon: Icons.check_rounded,
                  onPressed: _text.text.trim().isEmpty
                      ? null
                      : () => Navigator.pop(context, _text.text),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
