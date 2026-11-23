// ============================================================
// ADD / EDIT MEMBER  (web: UserMgmt/UserFormDialog.jsx)
// Name, phone, email, password, then locations: for each location
// the areas this person can use.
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

    final hid = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final p = SettingPalette(sheet);
        return Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Text(
                  'Add a location',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    for (final h in free)
                      ListTile(
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: p.subText,
                        ),
                        title: Text(h.value, style: TextStyle(color: p.text)),
                        onTap: () => Navigator.pop(sheet, h.key),
                      ),
                  ],
                ),
              ),
            ],
          ),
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
                  FadeSlideIn(
                    index: 0,
                    child: Text(
                      'Choose the locations this person works on and what '
                      'they can use in each.',
                      style: TextStyle(color: p.subText, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 1,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: p.softCard,
                      child: Column(
                        children: [
                          _Field(
                            label: 'Full name',
                            controller: _name,
                            icon: Icons.person_outline_rounded,
                            action: TextInputAction.next,
                            capitalize: true,
                          ),
                          _Field(
                            label: 'Phone number',
                            controller: _phone,
                            icon: Icons.call_outlined,
                            keyboard: TextInputType.phone,
                            action: TextInputAction.next,
                          ),
                          _Field(
                            label: 'Email',
                            controller: _email,
                            icon: Icons.mail_outline_rounded,
                            keyboard: TextInputType.emailAddress,
                            action: TextInputAction.next,
                            enabled: !_isEdit,
                            hint: _isEdit
                                ? 'The email cannot be changed.'
                                : null,
                          ),
                          _Field(
                            label: 'Password',
                            controller: _password,
                            icon: Icons.lock_outline_rounded,
                            obscure: _hidePassword,
                            hint: _isEdit
                                ? 'Leave empty to keep the current one.'
                                : null,
                            last: true,
                            suffix: IconButton(
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: p.subText,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeSlideIn(
                    index: 2,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Locations and access',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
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
                  const SizedBox(height: 12),
                  if (_locations.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 26,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        'Add at least one location for this user.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.subText, fontSize: 13),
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
                        onRemove: () => _removeLocation(l),
                      ),
                    ),
                ],
              ),
            ),
            _BottomBar(
              error: _error,
              label: _isEdit ? 'Save changes' : 'Create user',
              enabled: _canSave,
              loading: controller.isSaving,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.icon,
    this.keyboard,
    this.action,
    this.enabled = true,
    this.obscure = false,
    this.capitalize = false,
    this.hint,
    this.suffix,
    this.last = false,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final bool enabled;
  final bool obscure;
  final bool capitalize;
  final String? hint;
  final Widget? suffix;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: TextField(
        controller: controller,
        enabled: enabled,
        obscureText: obscure,
        keyboardType: keyboard,
        textInputAction: action,
        autocorrect: false,
        textCapitalization: capitalize
            ? TextCapitalization.words
            : TextCapitalization.none,
        style: TextStyle(color: p.text, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          prefixIcon: Icon(icon, size: 20),
          suffixIcon: suffix,
          filled: true,
          fillColor: p.inner,
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: p.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.name,
    required this.location,
    required this.roles,
    required this.onToggle,
    required this.onRemove,
  });

  final String name;
  final TeamLocation location;
  final Map<String, String> roles;
  final ValueChanged<String> onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final on = roles.values.where(location.has).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 18, color: p.primary),
              const SizedBox(width: 8),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$on of ${roles.length} areas',
                      style: TextStyle(color: p.subText, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                color: TAppColors.error,
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (roles.isEmpty)
            Text(
              'You have no areas you can give to others.',
              style: TextStyle(color: p.subText, fontSize: 12.5),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in roles.entries)
                    FilterChip(
                      label: Text(e.key),
                      selected: location.has(e.value),
                      onSelected: (_) => onToggle(e.value),
                      showCheckmark: true,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        color: location.has(e.value) ? p.primary : p.text,
                        fontWeight: location.has(e.value)
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      selectedColor: p.primary.withValues(alpha: .12),
                      checkmarkColor: p.primary,
                      backgroundColor: p.inner,
                      side: BorderSide(
                        color: location.has(e.value)
                            ? p.primary.withValues(alpha: .5)
                            : p.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.error,
    required this.label,
    required this.enabled,
    required this.loading,
    required this.onSave,
  });

  final String? error;
  final String label;
  final bool enabled;
  final RxBool loading;
  final VoidCallback onSave;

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
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            child: error == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: TAppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error!,
                            style: const TextStyle(
                              color: TAppColors.error,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Obx(
            () => AppButton(
              label: label,
              expand: true,
              loading: loading.value,
              onPressed: enabled ? onSave : null,
            ),
          ),
        ],
      ),
    );
  }
}
