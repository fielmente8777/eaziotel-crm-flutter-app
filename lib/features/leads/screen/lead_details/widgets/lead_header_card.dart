// ============================================================
// LEAD HEADER  (web LeadDetails/LeadHeader.jsx + AttemptedByPrompt.jsx)
// Who it is, where it stands, and the ways to reach them.
// ============================================================

import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/utils/turn_away_codes.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'ld_ui.dart';

class LeadHeaderCard extends StatelessWidget {
  const LeadHeaderCard({
    super.key,
    required this.lead,
    required this.openingWhatsapp,
    required this.onWhatsapp,
    required this.onCall,
    required this.onEmail,
    required this.onConvert,
    required this.onRename,
  });

  final LeadModel lead;
  final bool openingWhatsapp;
  final VoidCallback onWhatsapp;
  final VoidCallback onCall;
  final VoidCallback onEmail;
  final VoidCallback onConvert;
  final VoidCallback onRename;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final name = LeadInfo.name(lead);
    final phone = LeadInfo.phone(lead);
    final email = LeadInfo.email(lead);
    final created = LeadInfo.createdAt(lead);
    final status = (lead.status ?? '').trim();
    final followUp = LeadInfo.parseDate(lead.followUpDate);
    final followState = LeadInfo.followUpState(followUp);
    final convertedAt = LeadInfo.parseDate(lead.convertedAt);
    final source = (lead.createdFrom ?? '').trim();

    final badges = <Widget>[
      if (status.isNotEmpty)
        LdBadge(stageLabel(status), tone: LdColors.stage(status)),
      LdBadge(
        _title(LeadInfo.sourceLabel(lead)),
        tone: LdColors.source(source),
      ),
      if (status == 'Converted' && convertedAt != null)
        LdBadge(
          'Converted ${LeadInfo.dateTime(convertedAt)}'
          '${(lead.convertedBy ?? '').isNotEmpty ? ' by ${lead.convertedBy}' : ''}',
          tone: LdTone.green,
        ),
      if ((lead.turnAwayCode ?? '').isNotEmpty)
        LdBadge(turnAwayLabel(lead.turnAwayCode), tone: LdTone.red),
      if (followState == 'overdue')
        const LdBadge('Follow-up overdue', tone: LdTone.red)
      else if (followState == 'today')
        const LdBadge('Follow up today', tone: LdTone.amber)
      else if (followState == 'upcoming')
        const LdBadge('Follow-up scheduled', tone: LdTone.sky),
    ];

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: p.softCard,
      child: Stack(
        children: [
          // tinted band at the top (web: blue -> indigo -> emerald)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 78,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(
                      0xFF3B82F6,
                    ).withValues(alpha: p.isDark ? .28 : .2),
                    const Color(
                      0xFF6366F1,
                    ).withValues(alpha: p.isDark ? .22 : .15),
                    const Color(
                      0xFF10B981,
                    ).withValues(alpha: p.isDark ? .22 : .18),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 34, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _Avatar(name: name, source: source),
                    const SizedBox(width: 14),
                    Expanded(
                      child: PressScale(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onRename,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.text,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: p.subText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: badges),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: p.subText),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${LeadInfo.dateTime(created)} · ${LeadInfo.timeAgo(created)}',
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                ...[const SizedBox(height: 12), _StayBox(lead: lead)],
                const SizedBox(height: 16),
                // ---------- actions ----------
                if (phone.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'WhatsApp',
                          icon: Icons.chat_rounded,
                          color: const Color(0xFF059669),
                          expand: true,
                          loading: openingWhatsapp,
                          onPressed: openingWhatsapp ? null : onWhatsapp,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          label: 'Call',
                          icon: Icons.call_outlined,
                          variant: AppButtonVariant.secondary,
                          expand: true,
                          onPressed: onCall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    if (email.isNotEmpty) ...[
                      Expanded(
                        child: AppButton(
                          label: 'Email',
                          icon: Icons.mail_outline_rounded,
                          variant: AppButtonVariant.secondary,
                          expand: true,
                          onPressed: onEmail,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: email.isNotEmpty ? 2 : 1,
                      child: AppButton(
                        label: 'Convert to booking',
                        icon: Icons.event_available_rounded,
                        color: const Color(0xFF2563EB),
                        expand: true,
                        onPressed: onConvert,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _title(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// CHECK-IN date  [3 nights]  CHECK-OUT date, guests underneath
class _StayBox extends StatelessWidget {
  const _StayBox({required this.lead});

  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final s = LeadInfo.stay(lead);
    final day = DateFormat('EEE, d MMM');

    String show(String raw) {
      if (raw.isEmpty) return 'Not given';
      final full = LeadInfo.stayDateText(raw);
      // same year as now: shorter ("Thu, 10 Dec")
      final d = LeadInfo.parseStayDate(raw);
      return d != null && d.year == DateTime.now().year ? day.format(d) : full;
    }

    Widget side(String label, String raw, {bool end = false}) => Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: p.subText,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          show(raw),
          textAlign: end ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            color: raw.isEmpty ? p.subText : p.text,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: side('CHECK-IN', s.checkIn)),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: LdColors.base(
                    LdTone.blue,
                  ).withValues(alpha: p.isDark ? .2 : .1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  s.nights > 0
                      ? '${s.nights} night${s.nights == 1 ? '' : 's'}'
                      : '→',
                  style: TextStyle(
                    color: LdColors.of(LdTone.blue, p.isDark),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(child: side('CHECK-OUT', s.checkOut, end: true)),
            ],
          ),
          if (s.guests.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1, color: p.border),
            ),
            Row(
              children: [
                Icon(Icons.group_outlined, size: 16, color: p.subText),
                const SizedBox(width: 6),
                Text(
                  'Guests',
                  style: TextStyle(color: p.subText, fontSize: 12.5),
                ),
                const Spacer(),
                Text(
                  s.guests,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.source});

  final String name;
  final String source;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = name == 'Unknown'
        ? '?'
        : words.take(2).map((w) => w.characters.first.toUpperCase()).join();
    final tone = LdColors.source(source);
    final color = LdColors.of(tone, p.isDark);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // solid base so the band does not show through
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LdColors.base(tone).withValues(alpha: p.isDark ? .2 : .12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: LdColors.base(tone).withValues(alpha: .35),
              ),
            ),
            child: Text(
              initials,
              style: TextStyle(
                color: color,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (source.isNotEmpty)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: LdColors.base(tone),
                shape: BoxShape.circle,
                border: Border.all(color: p.card, width: 2),
              ),
              child: Icon(
                LeadsStyle.source(source).icon,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// ATTEMPTED BY BANNER (web AttemptedByPrompt, someone else is set)
// ============================================================

class LeadAttemptedByBanner extends StatelessWidget {
  const LeadAttemptedByBanner({
    super.key,
    required this.assignee,
    required this.saving,
    required this.onAssignMe,
    required this.onDismiss,
  });

  final String assignee;
  final bool saving;
  final VoidCallback onAssignMe;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final amber = LdColors.of(LdTone.amber, p.isDark);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: p.isDark ? .14 : .1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: .3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.person_add_alt_1_outlined, size: 20, color: amber),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: assignee,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                        text:
                            ' is set as Attempted by. If you are working on this '
                            'lead now, change it to you for better tracking.',
                      ),
                    ],
                  ),
                  style: TextStyle(color: p.text, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Change to me',
                  icon: Icons.how_to_reg_outlined,
                  size: AppButtonSize.small,
                  color: amber,
                  loading: saving,
                  onPressed: saving ? null : onAssignMe,
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Keep $assignee',
            color: p.subText,
            onPressed: saving ? null : onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Nobody is Attempted by yet: ask once (web dialog). true = set me.
Future<bool> askSetMeAsAttemptedBy(
  BuildContext context,
  String leadName,
) async {
  final p = LeadsPalette(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: CircleAvatar(
        radius: 22,
        backgroundColor: const Color(0xFF3B82F6).withValues(alpha: .15),
        child: Icon(
          Icons.person_add_alt_1_outlined,
          color: LdColors.of(LdTone.blue, p.isDark),
        ),
      ),
      title: const Text('Are you working on this lead?'),
      content: Text(
        'Nobody is set as Attempted by yet. Set yourself as Attempted by so the '
        'team knows who is following up ${leadName == 'Unknown' ? 'this guest' : leadName}, '
        'and the follow-up reminders reach you.',
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              label: 'Set me as Attempted by',
              icon: Icons.how_to_reg_outlined,
              expand: true,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Not now',
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ],
    ),
  );
  return ok == true;
}

/// Rename the lead (web LeadNameEditor)
Future<String?> askLeadName(BuildContext context, String current) {
  final field = TextEditingController(
    text: current == 'Unknown' ? '' : current,
  );
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Guest name'),
      content: TextField(
        controller: field,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Name'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Save',
                onPressed: () => Navigator.pop(ctx, field.text),
              ),
            ),
          ],
        ),
      ],
    ),
  ).whenComplete(
    () => Future.delayed(const Duration(milliseconds: 400), field.dispose),
  );
}
