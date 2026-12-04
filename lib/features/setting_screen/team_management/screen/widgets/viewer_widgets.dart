// ============================================================
// VIEW-ONLY LOGIN WIDGETS  (web: UserMgmt/components/ViewerLogins.jsx,
// ViewerAccessPicker.jsx)
//   ViewerIntroCard        : what a view-only login is + "x of 10 used"
//   ViewerCard             : one login (switch, can see, last sign-in)
//   ViewerAccessPicker     : properties + areas (null = all)
//   showViewerCredentials  : the Login ID + password to share (once)
//   showViewerPasswordSheet: new password (made or typed)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/team_viewers_controller.dart';
import '../../models/team_viewer.dart';
import 'team_ui.dart';

const _viewerColors = [Color(0xFF38BDF8), Color(0xFF0284C7)];

// ============================================================
// INTRO
// ============================================================

class ViewerIntroCard extends StatelessWidget {
  const ViewerIntroCard({
    super.key,
    required this.used,
    required this.onNew,
    required this.onSeveral,
  });

  final int used;
  final VoidCallback onNew;
  final VoidCallback onSeveral;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final full = used >= kMaxViewers;
    final share = (used / kMaxViewers).clamp(0.0, 1.0);

    return TeamCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _viewerColors,
                  ),
                ),
                child: const Icon(
                  Icons.visibility_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'View-only logins',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Sign-ins for people outside the hotel (an agency, an '
                      'auditor). Choose what each one sees. They can export '
                      'leads with your code, but change nothing and get no '
                      'notifications. What they do shows in Activity.',
                      style: TextStyle(
                        color: p.subText,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '$used of $kMaxViewers logins used',
                style: TextStyle(
                  color: full ? TeamColors.danger : p.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                full ? 'Limit reached' : '${kMaxViewers - used} left',
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(
                  height: 8,
                  color: p.isDark ? p.inner : const Color(0xFFEDEFF5),
                ),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 300),
                  curve: kEaseOut,
                  widthFactor: share,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: full
                            ? const [Color(0xFFF87171), TeamColors.danger]
                            : _viewerColors,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'New login',
                  icon: Icons.add_rounded,
                  size: AppButtonSize.small,
                  onPressed: full ? null : onNew,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Make several',
                  icon: Icons.playlist_add_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: full ? null : onSeveral,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ONE LOGIN
// ============================================================

class ViewerCard extends StatelessWidget {
  const ViewerCard({
    super.key,
    required this.viewer,
    required this.controller,
    required this.onAccess,
    required this.onPassword,
    required this.onRemove,
  });

  final ViewerLogin viewer;
  final TeamViewersController controller;
  final VoidCallback onAccess;
  final VoidCallback onPassword;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final v = viewer;
    final page = controller.page.value;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      curve: kEaseOut,
      opacity: v.enabled ? 1 : .72,
      child: TeamCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TeamAvatar(
                  initials: v.initials,
                  seed: v.loginId,
                  colors: v.enabled
                      ? _viewerColors
                      : const [Color(0xFF94A3B8), Color(0xFF64748B)],
                  badge: Icons.visibility_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              v.name.isEmpty ? v.loginId : v.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          TeamBadge(
                            v.enabled ? 'On' : 'Off',
                            color: v.enabled ? TeamColors.you : p.subText,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onLongPress: () => _copy(v.loginId, 'Login ID copied'),
                        child: Text(
                          v.loginId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 12.5,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Obx(
                  () => Switch.adaptive(
                    value: v.enabled,
                    onChanged: controller.busyId.value != null
                        ? null
                        : (on) => controller.setEnabled(v, on),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.isDark ? p.inner : const Color(0xFFF6F7FB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _line(
                    p,
                    Icons.apartment_rounded,
                    'Properties',
                    page.whereText(v.access),
                  ),
                  const SizedBox(height: 8),
                  _line(
                    p,
                    Icons.dashboard_customize_outlined,
                    'Can see',
                    page.whatText(v.access),
                  ),
                  const SizedBox(height: 8),
                  _line(
                    p,
                    Icons.schedule_rounded,
                    'Last sign-in',
                    teamTimeAgo(v.lastLoginAt),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Access',
                    icon: Icons.tune_rounded,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: onAccess,
                  ),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Password',
                    icon: Icons.key_rounded,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: onPassword,
                  ),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Remove',
                    icon: Icons.delete_outline_rounded,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    color: TeamColors.danger,
                    onPressed: onRemove,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(SettingPalette p, IconData icon, String label, String value) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: p.subText),
          const SizedBox(width: 8),
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.text,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );
}

void _copy(String text, String title) {
  Clipboard.setData(ClipboardData(text: text));
  HapticFeedback.lightImpact();
  AppSnackbar.success(title);
}

// ============================================================
// ACCESS PICKER
// ============================================================

class ViewerAccessPicker extends StatelessWidget {
  const ViewerAccessPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.properties,
    required this.areas,
  });

  final ViewerAccess value;
  final ValueChanged<ViewerAccess> onChanged;
  final List<ViewerProperty> properties;
  final List<ViewerArea> areas;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Group(
          title: 'Properties',
          allLabel: 'All properties',
          allHint: 'Includes properties added later',
          items: [for (final p in properties) (p.hid, p.name)],
          chosen: value.hids,
          onChanged: (hids) => onChanged(value.copyWith(hids: () => hids)),
        ),
        const SizedBox(height: 12),
        _Group(
          title: 'What they can see',
          allLabel: 'Everything',
          allHint:
              'Every area, except Team management (never shown to '
              'view-only logins)',
          items: [for (final a in areas) (a.id, a.label)],
          chosen: value.areas,
          onChanged: (ids) => onChanged(value.copyWith(areas: () => ids)),
        ),
        if (!value.isComplete)
          const Padding(
            padding: EdgeInsets.only(top: 10, left: 4),
            child: Text(
              'Pick at least one property and one area.',
              style: TextStyle(color: TeamColors.danger, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.allLabel,
    required this.allHint,
    required this.items,
    required this.chosen,
    required this.onChanged,
  });

  final String title;
  final String allLabel;
  final String allHint;
  final List<(String, String)> items;

  /// null = all
  final List<String>? chosen;
  final ValueChanged<List<String>?> onChanged;

  void _toggle(String id, bool on) {
    final current = chosen ?? [for (final i in items) i.$1];
    final next = on
        ? {...current, id}.toList()
        : current.where((x) => x != id).toList();
    onChanged(next.length == items.length ? null : next);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final all = chosen == null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: p.isDark ? p.inner : const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TeamSectionTitle(title),
          const SizedBox(height: 4),
          TeamCheckTile(
            value: all,
            title: allLabel,
            hint: allHint,
            onChanged: (on) => onChanged(on ? null : []),
          ),
          Divider(height: 10, color: p.border),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (id, label) in items)
                TeamChoiceChip(
                  label: label,
                  selected: all || chosen!.contains(id),
                  onTap: () => _toggle(id, !(all || chosen!.contains(id))),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// Tick chip (areas, properties); also used by the member form
class TeamChoiceChip extends StatelessWidget {
  const TeamChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return PressScale(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: kEaseOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? p.primary.withValues(alpha: .12)
                : (p.isDark ? p.card : Colors.white),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: kEaseOut,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: p.primary,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Text(
                label,
                style: TextStyle(
                  color: selected ? p.primary : p.text,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CREDENTIALS (shown once)
// ============================================================

Future<void> showViewerCredentials(
  BuildContext context,
  ViewerCredentials made, {
  String title = 'Share these sign-in details',
}) {
  const url = BaseUrl.dashboardSite;
  final v = made.viewer;
  return showTeamSheet(
    context,
    title: title,
    subtitle: made.password != null
        ? 'The password is shown only now. Copy it before you close this.'
        : 'Share the Login ID and the password you typed.',
    builder: (sheet) {
      final p = SettingPalette(sheet);
      Widget row(String label, String value, {bool secret = false}) =>
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: p.isDark ? p.inner : const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(color: p.subText, fontSize: 11.5),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        value,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                          letterSpacing: secret ? .5 : 0,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: Icons.copy_rounded,
                  color: p.primary,
                  tooltip: 'Copy',
                  onPressed: () => _copy(value, '$label copied'),
                ),
              ],
            ),
          );

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF0D9488)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${v.name.isEmpty ? v.loginId : v.name} can sign in now',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            row('Sign in at', url),
            row('Login ID', v.loginId),
            if (made.password != null)
              row('Password', made.password!, secret: true),
            const SizedBox(height: 4),
            AppButton(
              label: 'Copy all details',
              icon: Icons.content_copy_rounded,
              expand: true,
              onPressed: () => _copy(
                viewerShareText(v.loginId, made.password, url),
                'Details copied',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'They sign in at $url, typing the Login ID in the email box. '
              'Eazotel sends nothing to it.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 12, height: 1.45),
            ),
          ],
        ),
      );
    },
  );
}

// ============================================================
// NEW PASSWORD
// ============================================================

Future<void> showViewerPasswordSheet(
  BuildContext context, {
  required ViewerLogin viewer,
  required TeamViewersController controller,
}) async {
  final made = await showTeamSheet<ViewerCredentials>(
    context,
    title: 'Change the password',
    subtitle:
        'Of ${viewer.loginId}. The old password stops working at once and '
        'they are signed out.',
    builder: (sheet) => _PasswordBody(viewer: viewer, controller: controller),
  );
  if (made != null && context.mounted) {
    await showViewerCredentials(context, made, title: 'New password ready');
  }
}

class _PasswordBody extends StatefulWidget {
  const _PasswordBody({required this.viewer, required this.controller});
  final ViewerLogin viewer;
  final TeamViewersController controller;

  @override
  State<_PasswordBody> createState() => _PasswordBodyState();
}

class _PasswordBodyState extends State<_PasswordBody> {
  final _password = TextEditingController();
  bool _typed = false;
  bool _hide = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  bool get _ready => !_typed || _password.text.length >= kViewerPasswordMin;

  Future<void> _save() async {
    final made = await widget.controller.resetPassword(
      widget.viewer,
      password: _typed ? _password.text : null,
    );
    if (made == null || !mounted) return;
    // a typed password is only on this phone: show it with the ID
    Navigator.pop(
      context,
      _typed
          ? ViewerCredentials(viewer: made.viewer, password: _password.text)
          : made,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                      label: 'New password',
                      controller: _password,
                      icon: Icons.key_rounded,
                      obscure: _hide,
                      mono: true,
                      maxLength: 100,
                      helper: 'At least $kViewerPasswordMin characters',
                      onChanged: (_) => setState(() {}),
                      suffix: AppIconButton(
                        icon: _hide
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 36,
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 18),
          Obx(
            () => AppButton(
              label: 'Change password',
              icon: Icons.key_rounded,
              expand: true,
              loading: widget.controller.isSaving.value,
              onPressed: _ready ? _save : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Make one for me" | "I'll type one"
class ViewerPasswordChoice extends StatelessWidget {
  const ViewerPasswordChoice({
    super.key,
    required this.typed,
    required this.onChanged,
  });

  final bool typed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return TeamTabs<bool>(
      values: const [false, true],
      value: typed,
      label: (t) => t ? "I'll type one" : 'Make one for me',
      icon: (t) => t ? Icons.keyboard_rounded : Icons.auto_awesome_rounded,
      onChanged: onChanged,
    );
  }
}
