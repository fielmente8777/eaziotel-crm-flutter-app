// ============================================================
// TEAM WIDGETS  (web: UserMgmt/Usermanagement.jsx, components/TeamTable.jsx)
//   TeamStats       : Team size / Admins / Members
//   TeamScopeSwitch : This location | All locations
//   TeamMemberCard  : one member (phone-first layout of a table row)
//   TeamBadge       : Owner / Admin / Member / You / location pill
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/team_management_controller.dart';
import '../../models/team_member.dart';

// ============================================================
// STATS
// ============================================================

class TeamStats extends StatelessWidget {
  const TeamStats({
    super.key,
    required this.total,
    required this.admins,
    required this.members,
  });

  final int total;
  final int admins;
  final int members;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Stat('Team size', total, Icons.groups_outlined),
        const SizedBox(width: 10),
        _Stat('Admins', admins, Icons.verified_user_outlined),
        const SizedBox(width: 10),
        _Stat('Members', members, Icons.person_outline_rounded),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: p.softCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .5,
                    ),
                  ),
                ),
                Icon(icon, size: 15, color: p.subText),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: TextStyle(
                color: p.text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SCOPE SWITCH (segmented, thumb slides)
// ============================================================

class TeamScopeSwitch extends StatelessWidget {
  const TeamScopeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TeamScope value;
  final ValueChanged<TeamScope> onChanged;

  static const _labels = {
    TeamScope.location: 'This location',
    TeamScope.all: 'All locations',
  };

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final index = TeamScope.values.indexOf(value);

    return Container(
      height: 42,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: kEaseOut,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .08),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final s in TeamScope.values)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (s == value) return;
                          HapticFeedback.selectionClick();
                          onChanged(s);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: s == value ? p.text : p.subText,
                              fontSize: 12.5,
                              fontWeight: s == value
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            child: Text(_labels[s]!),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// BADGE
// ============================================================

class TeamBadge extends StatelessWidget {
  const TeamBadge(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================
// MEMBER CARD
// ============================================================

class TeamMemberCard extends StatelessWidget {
  const TeamMemberCard({
    super.key,
    required this.member,
    required this.controller,
    required this.onEdit,
    required this.onRemove,
  });

  final TeamMember member;
  final TeamManagementController controller;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  static const _maxLocations = 2;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final m = member;
    final hid = controller.hid;
    final isYou =
        m.email.isNotEmpty && m.email.toLowerCase() == controller.myEmail;
    final manageable = controller.canManage && !m.isAdmin;

    final (roleLabel, roleColor) = m.isOwner
        ? ('Owner', TAppColors.warning)
        : m.isAdmin
        ? ('Admin', const Color(0xFF8B5CF6))
        : ('Member', p.subText);

    final count = m.accessCount(hid);
    final access = m.isAdmin
        ? 'Full access'
        : count == 0
        ? 'No access'
        : '$count ${count == 1 ? 'area' : 'areas'}';

    final card = Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: m.isAdmin ? p.primary : p.inner,
                child: Text(
                  m.initials,
                  style: TextStyle(
                    color: m.isAdmin ? Colors.white : p.subText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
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
                            m.name.isEmpty ? '—' : m.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isYou) ...[
                          const SizedBox(width: 6),
                          const TeamBadge('You', color: Color(0xFF0EA5E9)),
                        ],
                      ],
                    ),
                    Text(
                      m.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.subText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TeamBadge(roleLabel, color: roleColor),
              if (manageable)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, color: p.subText),
                  onSelected: (v) => v == 'edit' ? onEdit() : onRemove(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined, size: 20),
                        title: Text('Edit member'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: TAppColors.error,
                        ),
                        title: Text(
                          'Remove',
                          style: TextStyle(color: TAppColors.error),
                        ),
                      ),
                    ),
                  ],
                )
              else
                const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(
              children: [
                _Line(
                  icon: Icons.call_outlined,
                  child: _text(m.phone.isEmpty ? '—' : m.phone, p),
                ),
                _Line(
                  icon: Icons.location_on_outlined,
                  child: _locations(p, hid),
                ),
                _Line(
                  icon: Icons.lock_open_rounded,
                  child: _text(
                    '$access here',
                    p,
                    faint: !m.isAdmin && count == 0,
                  ),
                ),
                _Line(
                  icon: Icons.event_outlined,
                  last: true,
                  child: _text('Added ${m.addedLabel}', p, faint: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!manageable) return card;
    return PressScale(
      child: GestureDetector(onTap: onEdit, child: card),
    );
  }

  Widget _text(String text, SettingPalette p, {bool faint = false}) => Text(
    text,
    style: TextStyle(color: faint ? p.subText : p.text, fontSize: 12.5),
  );

  Widget _locations(SettingPalette p, String hid) {
    if (member.isAdmin) return _text('All locations', p);
    final list = member.locations;
    if (list.isEmpty) return _text('No location', p, faint: true);

    final shown = list.take(_maxLocations);
    final hidden = list.length - shown.length;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final l in shown)
          TeamBadge(
            controller.locationName(l),
            color: l.hid == hid ? p.primary : p.subText,
          ),
        if (hidden > 0)
          Text(
            '+$hidden more',
            style: TextStyle(color: p.subText, fontSize: 11.5),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.child, this.last = false});

  final IconData icon;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: p.subText),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

// ============================================================
// REMOVE CONFIRM
// ============================================================

Future<bool> confirmRemoveMember(BuildContext context, TeamMember m) async {
  final p = SettingPalette(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: p.card,
      title: const Text('Remove team member'),
      content: Text(
        'Remove ${m.name.isEmpty ? m.email : m.name} from the team? They will '
        'no longer be able to sign in. This cannot be undone.',
        style: TextStyle(color: p.subText, fontSize: 13.5),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(dialog, false),
        ),
        AppButton(
          label: 'Remove',
          size: AppButtonSize.small,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.pop(dialog, true),
        ),
      ],
    ),
  );
  return ok == true;
}
