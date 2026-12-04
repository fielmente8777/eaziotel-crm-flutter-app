// ============================================================
// ADD / EDIT MEMBER  (web: UserMgmt/UserFormDialog.jsx)
// Details -> locations (for each, the areas this person can use) ->
// "Copy access from" another member -> "Email them that their account
// is ready" (new members only, gian-new welcome email).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/team_management_controller.dart';
import '../models/team_member.dart';
import 'viewer_form_screen.dart' show TeamBottomBar;
import 'widgets/team_ui.dart';
import 'widgets/viewer_widgets.dart' show TeamChoiceChip;

class TeamMemberFormScreen extends StatefulWidget {
  const TeamMemberFormScreen({super.key, this.member});

  /// null = add
  final TeamMember? member;

  @override
  State<TeamMemberFormScreen> createState() => _TeamMemberFormScreenState();
}

class _TeamMemberFormScreenState extends State<TeamMemberFormScreen> {
  final controller = Get.find<TeamManagementController>();

  late final _name = TextEditingController(text: widget.member?.name);
  late final _phone = TextEditingController(text: widget.member?.phone);
  late final _email = TextEditingController(text: widget.member?.email);
  final _password = TextEditingController();
  late List<TeamLocation> _locations = [...?widget.member?.locations];

  bool _hidePassword = true;
  bool _sendWelcome = true;
  String? _error;

  bool get _isEdit => widget.member != null;

  bool get _canSave =>
      _name.text.trim().isNotEmpty &&
      _phone.text.trim().isNotEmpty &&
      _email.text.trim().isNotEmpty &&
      (_isEdit || _password.text.isNotEmpty) &&
      _locations.isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _phone, _email, _password]) {
      c.addListener(_changed);
    }
  }

  void _changed() => setState(() => _error = null);

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  // ============================================================
  // LOCATIONS
  // ============================================================

  Future<void> _addLocation() async {
    final free = controller.hotels.entries
        .where((h) => !_locations.any((l) => l.hid == h.key))
        .toList();
    if (free.isEmpty) return;

    final hid = await showTeamSheet<String>(
      context,
      title: 'Add a location',
      subtitle: 'Then choose what they can use there.',
      builder: (sheet) {
        final p = SettingPalette(sheet);
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 4, bottom: 18),
          children: [
            for (final h in free)
              ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.apartment_rounded,
                    size: 19,
                    color: p.primary,
                  ),
                ),
                title: Text(
                  h.value,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w500),
                ),
                onTap: () => Navigator.pop(sheet, h.key),
              ),
          ],
        );
      },
    );
    if (hid == null) return;
    setState(() {
      _error = null;
      _locations = [
        ..._locations,
        TeamLocation(hid: hid, name: controller.hotels[hid] ?? ''),
      ];
    });
  }

  Future<void> _copyFrom() async {
    final sources = controller.copySources(widget.member?.email);
    if (sources.isEmpty) return;
    final picked = await showTeamSheet<TeamMember>(
      context,
      title: 'Copy access from',
      subtitle: 'Their locations and areas replace the ones below.',
      builder: (sheet) {
        final p = SettingPalette(sheet);
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 4, bottom: 18),
          children: [
            for (final m in sources)
              ListTile(
                leading: TeamAvatar(
                  initials: m.initials,
                  seed: m.email,
                  size: 38,
                ),
                title: Text(
                  m.name.isEmpty ? m.email : m.name,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${m.locations.length} '
                  '${m.locations.length == 1 ? 'location' : 'locations'}',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
                onTap: () => Navigator.pop(sheet, m),
              ),
          ],
        );
      },
    );
    if (picked == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _locations = controller.copiedLocations(picked);
    });
  }

  void _toggle(TeamLocation location, String key) {
    HapticFeedback.selectionClick();
    // new users are stored with "true"; edits with a boolean (same as web)
    final value = location.has(key) ? false : (_isEdit ? true : 'true');
    setState(() {
      _locations = [
        for (final l in _locations)
          l.hid == location.hid ? l.withAccess(key, value) : l,
      ];
    });
  }

  void _setAll(TeamLocation location, Iterable<String> keys, bool on) {
    HapticFeedback.selectionClick();
    final value = on ? (_isEdit ? true : 'true') : false;
    setState(() {
      _locations = [
        for (final l in _locations)
          l.hid == location.hid
              ? keys.fold(l, (x, k) => x.withAccess(k, value))
              : l,
      ];
    });
  }

  void _removeLocation(TeamLocation location) => setState(
    () => _locations = _locations.where((l) => l.hid != location.hid).toList(),
  );

  // ============================================================
  // SAVE
  // ============================================================

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!GetUtils.isEmail(_email.text.trim())) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    final error = await controller.save(
      isEdit: _isEdit,
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      password: _password.text,
      locations: _locations,
      sendWelcome: _sendWelcome,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final roles = controller.grantableRoles;
    final canAddMore = controller.hotels.keys.any(
      (hid) => !_locations.any((l) => l.hid == hid),
    );
    final canCopy = controller.copySources(widget.member?.email).isNotEmpty;
    final m = widget.member;

    return Scaffold(
      backgroundColor: p.isDark
          ? TAppColors.darkBackground
          : TAppColors.lightBackground,
      appBar: AppBar(title: Text(_isEdit ? 'Edit member' : 'Add member')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (m != null)
                    FadeSlideIn(
                      index: 0,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          children: [
                            TeamAvatar(
                              initials: m.initials,
                              seed: m.email,
                              size: 52,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.name.isEmpty ? m.email : m.name,
                                    style: TextStyle(
                                      color: p.text,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Added ${m.addedLabel}',
                                    style: TextStyle(
                                      color: p.subText,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    FadeSlideIn(
                      index: 0,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          'Choose the locations this person works on and what '
                          'they can use in each.',
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                  FadeSlideIn(
                    index: 1,
                    child: TeamCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TeamSectionTitle('Details'),
                          const SizedBox(height: 12),
                          TeamField(
                            label: 'Full name',
                            controller: _name,
                            icon: Icons.person_outline_rounded,
                            action: TextInputAction.next,
                            capitalize: true,
                          ),
                          const SizedBox(height: 14),
                          TeamField(
                            label: 'Phone number',
                            controller: _phone,
                            icon: Icons.call_outlined,
                            keyboard: TextInputType.phone,
                            action: TextInputAction.next,
                          ),
                          const SizedBox(height: 14),
                          TeamField(
                            label: 'Email',
                            controller: _email,
                            icon: Icons.mail_outline_rounded,
                            keyboard: TextInputType.emailAddress,
                            action: TextInputAction.next,
                            enabled: !_isEdit,
                            helper: _isEdit
                                ? 'The email cannot be changed.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TeamField(
                            label: 'Password',
                            controller: _password,
                            icon: Icons.lock_outline_rounded,
                            obscure: _hidePassword,
                            helper: _isEdit
                                ? 'Leave empty to keep the current one.'
                                : null,
                            suffix: AppIconButton(
                              icon: _hidePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 36,
                              color: p.subText,
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FadeSlideIn(
                    index: 2,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Locations and access',
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${_locations.length} '
                                '${_locations.length == 1 ? 'location' : 'locations'}',
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canAddMore)
                          AppButton(
                            label: 'Add location',
                            icon: Icons.add_location_alt_outlined,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.tonal,
                            onPressed: _addLocation,
                          ),
                      ],
                    ),
                  ),
                  if (canCopy) ...[
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      index: 3,
                      child: PressScale(
                        child: GestureDetector(
                          onTap: _copyFrom,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: p.primary.withValues(alpha: .07),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: p.primary.withValues(alpha: .35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.content_copy_rounded,
                                  size: 18,
                                  color: p.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Copy access from a team member',
                                    style: TextStyle(
                                      color: p.primary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: p.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_locations.isEmpty)
                    TeamCard(
                      child: TeamEmpty(
                        icon: Icons.add_location_alt_rounded,
                        title: 'No location yet',
                        text: 'Add at least one location for this user.',
                        action: canAddMore
                            ? AppButton(
                                label: 'Add location',
                                icon: Icons.add_rounded,
                                size: AppButtonSize.small,
                                onPressed: _addLocation,
                              )
                            : null,
                      ),
                    ),
                  for (final l in _locations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LocationCard(
                        name: controller.locationName(l),
                        location: l,
                        roles: roles,
                        onToggle: (key) => _toggle(l, key),
                        onAll: (on) => _setAll(l, roles.values, on),
                        onRemove: () => _removeLocation(l),
                      ),
                    ),
                  if (!_isEdit) ...[
                    const SizedBox(height: 4),
                    TeamCard(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      child: TeamCheckTile(
                        value: _sendWelcome,
                        title: 'Email them that their account is ready',
                        hint:
                            'The sign-in link and their login email. The '
                            'password is never included: share it with them '
                            'yourself.',
                        onChanged: (v) => setState(() => _sendWelcome = v),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            TeamBottomBar(
              top: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: kEaseOut,
                child: _error == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: TeamColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: TeamColors.danger,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              child: Obx(
                () => AppButton(
                  label: _isEdit ? 'Save changes' : 'Create user',
                  icon: _isEdit
                      ? Icons.check_rounded
                      : Icons.person_add_alt_1_rounded,
                  expand: true,
                  loading: controller.isSaving.value,
                  onPressed: _canSave ? _save : null,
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
// ONE LOCATION
// ============================================================

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.name,
    required this.location,
    required this.roles,
    required this.onToggle,
    required this.onAll,
    required this.onRemove,
  });

  final String name;
  final TeamLocation location;
  final Map<String, String> roles;
  final ValueChanged<String> onToggle;
  final ValueChanged<bool> onAll;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final on = roles.values.where(location.has).length;
    final all = roles.isNotEmpty && on == roles.length;
    final share = roles.isEmpty ? 0.0 : on / roles.length;

    return TeamCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.apartment_rounded,
                  size: 19,
                  color: p.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$on of ${roles.length} areas',
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                color: TeamColors.danger,
                size: 36,
                tooltip: 'Remove this location',
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(
                    height: 5,
                    color: p.isDark ? p.inner : const Color(0xFFEDEFF5),
                  ),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 220),
                    curve: kEaseOut,
                    widthFactor: share,
                    child: Container(height: 5, color: p.primary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (roles.isEmpty)
            Text(
              'You have no areas you can give to others.',
              style: TextStyle(color: p.subText, fontSize: 12.5),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in roles.entries)
                    TeamChoiceChip(
                      label: e.key,
                      selected: location.has(e.value),
                      onTap: () => onToggle(e.value),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: all ? 'Clear all' : 'Select all',
                icon: all ? Icons.remove_done_rounded : Icons.done_all_rounded,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: () => onAll(!all),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
