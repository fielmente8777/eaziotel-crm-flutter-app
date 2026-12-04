// ============================================================
// MAKE A VIEW-ONLY LOGIN  (web: ViewerLogins.jsx CreateViewerDialog)
// Who will use it -> Login ID (suggested from the name) -> password
// (made or typed) -> optional limit on what they see. After saving the
// sign-in details are shown once, then the page closes.
//
// ViewerAccessScreen (same file): change what a login can see.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/team_viewers_controller.dart';
import '../models/team_viewer.dart';
import 'widgets/team_ui.dart';
import 'widgets/viewer_widgets.dart';

class ViewerFormScreen extends StatefulWidget {
  const ViewerFormScreen({super.key});

  @override
  State<ViewerFormScreen> createState() => _ViewerFormScreenState();
}

class _ViewerFormScreenState extends State<ViewerFormScreen> {
  final c = Get.find<TeamViewersController>();
  final _name = TextEditingController();
  final _loginId = TextEditingController();
  final _password = TextEditingController();
  final _nameFocus = FocusNode();

  bool _typed = false;
  bool _hide = true;
  bool _limit = false;
  bool _suggesting = false;
  ViewerAccess _access = ViewerAccess.all;

  @override
  void initState() {
    super.initState();
    // suggest a Login ID when the name field is left (web onBlur)
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus) _suggest();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _loginId.dispose();
    _password.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    final name = _name.text.trim();
    if (name.length < 2 || _loginId.text.trim().isNotEmpty) return;
    setState(() => _suggesting = true);
    final id = await c.suggestLoginId(name);
    if (!mounted) return;
    setState(() {
      _suggesting = false;
      if (id.isNotEmpty && _loginId.text.trim().isEmpty) _loginId.text = id;
    });
  }

  String get _id => _loginId.text.trim().toLowerCase();

  String? get _idProblem => _id.isEmpty ? null : viewerLoginIdProblem(_id);

  bool get _ready =>
      (_name.text.trim().length >= 2 ||
          (_id.isNotEmpty && _idProblem == null)) &&
      _idProblem == null &&
      (!_typed || _password.text.length >= kViewerPasswordMin) &&
      (!_limit || _access.isComplete);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final made = await c.create(
      name: _name.text,
      loginId: _id,
      password: _typed ? _password.text : null,
      access: _limit ? _access : null,
    );
    if (made == null || !mounted) return;
    final shown = _typed
        ? ViewerCredentials(viewer: made.viewer, password: _password.text)
        : made;
    await showViewerCredentials(context, shown);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final page = c.page.value;

    return Scaffold(
      backgroundColor: p.isDark
          ? TAppColors.darkBackground
          : TAppColors.lightBackground,
      appBar: AppBar(title: const Text('New view-only login')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: Text(
                      'For someone outside the hotel, such as your agency. '
                      'They can look and export leads with your code, change '
                      'nothing, and get no notifications.',
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 1,
                    child: TeamCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TeamField(
                            label: 'Who will use it',
                            controller: _name,
                            focusNode: _nameFocus,
                            icon: Icons.badge_outlined,
                            capitalize: true,
                            maxLength: 60,
                            action: TextInputAction.next,
                            hint: _id.isNotEmpty
                                ? viewerNameFor(_id)
                                : 'Spectra',
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 16),
                          TeamField(
                            label: 'Login ID',
                            controller: _loginId,
                            icon: Icons.alternate_email_rounded,
                            keyboard: TextInputType.emailAddress,
                            mono: true,
                            maxLength: kViewerLoginIdMax,
                            hint: 'name@company.com',
                            error: _idProblem,
                            helper:
                                'Their email (name@company.com) or two words '
                                'joined by a dot. Left empty, one is made.',
                            onChanged: (v) {
                              final clean = v.replaceAll(RegExp(r'\s+'), '');
                              if (clean != v) {
                                _loginId.value = TextEditingValue(
                                  text: clean,
                                  selection: TextSelection.collapsed(
                                    offset: clean.length,
                                  ),
                                );
                              }
                              setState(() {});
                            },
                            suffix: _suggesting
                                ? const Padding(
                                    padding: EdgeInsets.all(14),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 2,
                    child: TeamCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TeamSectionTitle('Password'),
                          const SizedBox(height: 10),
                          ViewerPasswordChoice(
                            typed: _typed,
                            onChanged: (t) => setState(() => _typed = t),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: kEaseOut,
                            child: _typed
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 14),
                                    child: TeamField(
                                      label: 'Password',
                                      controller: _password,
                                      icon: Icons.key_rounded,
                                      obscure: _hide,
                                      mono: true,
                                      maxLength: 100,
                                      helper:
                                          'At least $kViewerPasswordMin '
                                          'characters',
                                      onChanged: (_) => setState(() {}),
                                      suffix: AppIconButton(
                                        icon: _hide
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 36,
                                        onPressed: () =>
                                            setState(() => _hide = !_hide),
                                      ),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      'A strong password is made and shown '
                                      'once after saving.',
                                      style: TextStyle(
                                        color: p.subText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 3,
                    child: TeamCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TeamCheckTile(
                            value: _limit,
                            title: 'Limit what they can see',
                            hint: _limit
                                ? null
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
                  ),
                ],
              ),
            ),
            TeamBottomBar(
              child: Obx(
                () => AppButton(
                  label: 'Make login',
                  icon: Icons.visibility_rounded,
                  expand: true,
                  loading: c.isSaving.value,
                  onPressed: _ready ? _save : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CHANGE ACCESS (signs the login out)
// ============================================================

class ViewerAccessScreen extends StatefulWidget {
  const ViewerAccessScreen({super.key, required this.viewer});
  final ViewerLogin viewer;

  @override
  State<ViewerAccessScreen> createState() => _ViewerAccessScreenState();
}

class _ViewerAccessScreenState extends State<ViewerAccessScreen> {
  final c = Get.find<TeamViewersController>();
  late ViewerAccess _access = widget.viewer.access;

  Future<void> _save() async {
    if (await c.setAccess(widget.viewer, _access) && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final page = c.page.value;
    final v = widget.viewer;

    return Scaffold(
      backgroundColor: p.isDark
          ? TAppColors.darkBackground
          : TAppColors.lightBackground,
      appBar: AppBar(title: const Text('What they can see')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  TeamCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        TeamAvatar(
                          initials: v.initials,
                          seed: v.loginId,
                          size: 40,
                          colors: const [Color(0xFF38BDF8), Color(0xFF0284C7)],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.name.isEmpty ? v.loginId : v.name,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                v.loginId,
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: TeamColors.owner,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Saving signs them out, so their menu matches at '
                          'the next sign-in.',
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ViewerAccessPicker(
                    value: _access,
                    properties: page.properties,
                    areas: page.areas,
                    onChanged: (a) => setState(() => _access = a),
                  ),
                ],
              ),
            ),
            TeamBottomBar(
              child: Obx(
                () => AppButton(
                  label: 'Save',
                  icon: Icons.check_rounded,
                  expand: true,
                  loading: c.isSaving.value,
                  onPressed: _access.isComplete ? _save : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar of a form page (card colour, hairline on top)
class TeamBottomBar extends StatelessWidget {
  const TeamBottomBar({super.key, required this.child, this.top});
  final Widget child;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [?top, child],
      ),
    );
  }
}
