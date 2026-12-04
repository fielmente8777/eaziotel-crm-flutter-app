// ============================================================
// TEAM ACTIVITY WIDGETS  (web: TeamActivity.jsx, ActivityDetailDialog.jsx)
//   ActivityDayHeader   : TODAY / YESTERDAY / date
//   ActivityTile        : one line on the timeline rail
//   showActivityDetail  : the whole line (who, from, property, details)
//   ActivityPersonButton + showActivityPersonPicker : one person or everyone
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../models/team_activity.dart';
import 'team_ui.dart';

class ActivityDayHeader extends StatelessWidget {
  const ActivityDayHeader(this.day, {super.key});
  final String day;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
    child: TeamSectionTitle(day),
  );
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.item,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final TeamActivityItem item;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  static final _time = DateFormat('h:mm a');

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final c = item.byViewer
        ? TeamColors.viewer
        : item.action.startsWith('team.')
        ? TeamColors.admin
        : item.action == 'member.signed_in'
        ? TeamColors.you
        : p.primary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the rail
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 14,
                  color: first ? Colors.transparent : p.border,
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: .12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.isDark ? p.inner : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: Icon(item.icon, size: 15, color: c),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: last ? Colors.transparent : p.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PressScale(
                child: GestureDetector(
                  onTap: onTap,
                  child: TeamCard(
                    padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item.who,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.subText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  if (item.byViewer) ...[
                                    const SizedBox(width: 6),
                                    const TeamBadge(
                                      'View-only',
                                      color: TeamColors.viewer,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _time.format(item.at),
                          style: TextStyle(
                            color: p.subText,
                            fontSize: 11.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: p.subText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DETAIL
// ============================================================

Future<void> showActivityDetail(
  BuildContext context, {
  required TeamActivityItem item,
  required Map<String, String> propertyNames,
}) {
  final full = DateFormat('EEEE, d MMMM yyyy · h:mm:ss a');
  return showTeamSheet(
    context,
    title: item.text,
    subtitle: full.format(item.at),
    builder: (sheet) {
      final p = SettingPalette(sheet);
      final details = item.details.entries
          .where((e) => !(e.key == 'viewer' && item.byViewer))
          .toList();

      Widget row(String label, Widget value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: TextStyle(color: p.subText, fontSize: 12.5),
              ),
            ),
            Expanded(child: value),
          ],
        ),
      );
      Widget text(String v, {bool mono = false}) => SelectableText(
        v,
        style: TextStyle(
          color: p.text,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: mono ? 'monospace' : null,
        ),
      );

      final rows = <Widget>[
        row(
          'Who',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  text(item.who),
                  if (item.byViewer)
                    const TeamBadge('View-only login', color: TeamColors.owner),
                  if (item.actorKind == 'staff')
                    const TeamBadge('Eazotel team', color: TeamColors.viewer),
                ],
              ),
              if (item.actorName.isNotEmpty && item.actorEmail.isNotEmpty)
                Text(
                  item.actorEmail,
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
            ],
          ),
        ),
        row(
          'Done from',
          text(
            activitySourceText[item.source] ??
                (item.source.isEmpty ? '—' : item.source),
          ),
        ),
        row(
          'Property',
          text(
            item.hid.isEmpty
                ? 'Whole account'
                : (propertyNames[item.hid] ?? item.hid),
          ),
        ),
        if (item.ip.isNotEmpty) row('IP address', text(item.ip, mono: true)),
        for (final e in details)
          row(
            activityDetailLabels[e.key] ?? e.key,
            text(activityValue(e.value)),
          ),
        row('Recorded as', text(item.action, mono: true)),
      ];

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: p.isDark ? p.inner : const Color(0xFFF6F7FB),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, color: p.border),
                rows[i],
              ],
            ],
          ),
        ),
      );
    },
  );
}

// ============================================================
// PERSON FILTER
// ============================================================

/// One person to filter the activity by
typedef ActivityPerson = ({String id, String name, String hint, bool viewer});

class ActivityPersonButton extends StatelessWidget {
  const ActivityPersonButton({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: kEaseOut,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: active
                ? p.primary.withValues(alpha: .12)
                : (p.isDark ? p.card : Colors.white),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? p.primary
                  : (p.isDark ? p.border : Colors.transparent),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_rounded,
                size: 18,
                color: active ? p.primary : p.subText,
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? p.primary : p.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: active ? p.primary : p.subText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// null = closed without a choice, '' = everyone
Future<String?> showActivityPersonPicker(
  BuildContext context, {
  required List<ActivityPerson> people,
  required String current,
}) {
  return showTeamSheet<String>(
    context,
    title: 'Whose activity',
    builder: (sheet) {
      final p = SettingPalette(sheet);
      Widget tile({
        required String id,
        required String name,
        String? hint,
        required Widget leading,
      }) {
        final on = id == current;
        return ListTile(
          onTap: () => Navigator.pop(sheet, id),
          leading: leading,
          title: Text(
            name,
            style: TextStyle(
              color: on ? p.primary : p.text,
              fontSize: 14,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          subtitle: hint == null || hint.isEmpty
              ? null
              : Text(hint, style: TextStyle(color: p.subText, fontSize: 12)),
          trailing: on
              ? Icon(Icons.check_circle_rounded, color: p.primary)
              : null,
        );
      }

      final team = people.where((x) => !x.viewer).toList();
      final viewers = people.where((x) => x.viewer).toList();
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          tile(
            id: '',
            name: 'Everyone on the team',
            leading: CircleAvatar(
              backgroundColor: p.primary.withValues(alpha: .12),
              child: Icon(Icons.groups_rounded, color: p.primary, size: 20),
            ),
          ),
          for (final x in team)
            tile(
              id: x.id,
              name: x.name,
              hint: x.hint,
              leading: TeamAvatar(
                initials: _initials(x.name),
                seed: x.hint,
                size: 38,
              ),
            ),
          if (viewers.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: TeamSectionTitle('View-only logins'),
            ),
            for (final x in viewers)
              tile(
                id: x.id,
                name: x.name,
                hint: x.hint,
                leading: TeamAvatar(
                  initials: _initials(x.name),
                  seed: x.hint,
                  size: 38,
                  colors: const [Color(0xFF38BDF8), Color(0xFF0284C7)],
                ),
              ),
          ],
        ],
      );
    },
  );
}

String _initials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  final text = words.length > 1
      ? words.first[0] + words.elementAt(1)[0]
      : words.first.substring(0, words.first.length < 2 ? 1 : 2);
  return text.toUpperCase();
}
