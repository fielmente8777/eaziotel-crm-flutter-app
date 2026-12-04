// ============================================================
// MEMBER WIDGETS  (web: UserMgmt/components/TeamTable.jsx)
//   TeamMemberCard     : one member (avatar, role, contact, places, access)
//   showMemberActions  : Edit / Remove sheet
//   confirmRemoveMember
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/team_management_controller.dart';
import '../../models/team_member.dart';
import 'team_ui.dart';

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

    final (roleLabel, roleColor, roleIcon) = m.isOwner
        ? ('Owner', TeamColors.owner, Icons.workspace_premium_rounded)
        : m.isAdmin
        ? ('Admin', TeamColors.admin, Icons.verified_user_rounded)
        : ('Member', p.subText, Icons.person_rounded);

    final roles = TeamAccess.roles.length;
    final count = m.accessCount(hid);
    final share = m.isAdmin ? 1.0 : (count / roles).clamp(0.0, 1.0);
    final accessText = m.isAdmin
        ? 'Full access'
        : !m.worksAt(hid)
        ? 'Not at this location'
        : count == 0
        ? 'No access here'
        : '$count of $roles areas here';
    final barColor = m.isAdmin
        ? TeamColors.admin
        : count == 0
        ? p.border
        : p.primary;

    final card = TeamCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TeamAvatar(
                initials: m.initials,
                seed: m.email,
                colors: m.isOwner
                    ? const [Color(0xFFF59E0B), Color(0xFFEA580C)]
                    : m.isAdmin
                    ? const [TeamColors.indigo, TeamColors.violet]
                    : null,
                badge: m.isAdmin ? Icons.star_rounded : null,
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
                            m.name.isEmpty ? m.email : m.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isYou) ...[
                          const SizedBox(width: 6),
                          const TeamBadge('You', color: TeamColors.you),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.subText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TeamBadge(roleLabel, color: roleColor, icon: roleIcon),
              if (manageable)
                AppIconButton(
                  icon: Icons.more_vert_rounded,
                  color: p.subText,
                  size: 36,
                  onPressed: () => showMemberActions(
                    context,
                    member: m,
                    onEdit: onEdit,
                    onRemove: onRemove,
                  ),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (m.phone.isNotEmpty) _chip(p, Icons.call_rounded, m.phone),
                ..._locationChips(p, hid),
                _chip(p, Icons.event_rounded, 'Added ${m.addedLabel}'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 14, color: p.subText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    accessText,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      children: [
                        Container(
                          height: 6,
                          color: p.isDark ? p.inner : const Color(0xFFEDEFF5),
                        ),
                        FractionallySizedBox(
                          widthFactor: share,
                          child: Container(height: 6, color: barColor),
                        ),
                      ],
                    ),
                  ),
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

  Widget _chip(SettingPalette p, IconData icon, String text, {Color? color}) {
    final c = color ?? p.subText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color != null
            ? color.withValues(alpha: .1)
            : (p.isDark ? p.inner : const Color(0xFFF4F5F9)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: c),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color ?? p.text,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _locationChips(SettingPalette p, String hid) {
    if (member.isAdmin) {
      return [_chip(p, Icons.location_on_rounded, 'All locations')];
    }
    final list = [...member.locations]
      ..sort((a, b) => (a.hid == hid ? 0 : 1).compareTo(b.hid == hid ? 0 : 1));
    if (list.isEmpty) {
      return [_chip(p, Icons.location_off_rounded, 'No location')];
    }
    final shown = list.take(_maxLocations).toList();
    final hidden = list.length - shown.length;
    return [
      for (final l in shown)
        _chip(
          p,
          Icons.location_on_rounded,
          controller.locationName(l),
          color: l.hid == hid ? p.primary : null,
        ),
      if (hidden > 0) _chip(p, Icons.add_rounded, '$hidden more'),
    ];
  }
}

// ============================================================
// ACTIONS
// ============================================================

Future<void> showMemberActions(
  BuildContext context, {
  required TeamMember member,
  required VoidCallback onEdit,
  required VoidCallback onRemove,
}) {
  return showTeamSheet(
    context,
    title: member.name.isEmpty ? member.email : member.name,
    subtitle: member.email,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamSheetAction(
            icon: Icons.edit_rounded,
            label: 'Edit member',
            hint: 'Details, locations and access',
            onTap: () {
              Navigator.pop(sheet);
              onEdit();
            },
          ),
          TeamSheetAction(
            icon: Icons.person_remove_rounded,
            label: 'Remove from team',
            hint: 'They can no longer sign in',
            danger: true,
            onTap: () {
              Navigator.pop(sheet);
              onRemove();
            },
          ),
        ],
      ),
    ),
  );
}

Future<bool> confirmRemoveMember(
  BuildContext context,
  TeamMember m,
) => confirmTeamAction(
  context,
  title: 'Remove team member',
  message:
      'Remove ${m.name.isEmpty ? m.email : m.name} from the team? They will '
      'no longer be able to sign in. This cannot be undone.',
  confirm: 'Remove',
);
