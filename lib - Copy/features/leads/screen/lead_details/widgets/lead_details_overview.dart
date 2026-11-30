// ============================================================
// LEAD OVERVIEW (real data only)
//
//   Message     : what the guest wrote (Subject + Message), quote style
//   Stay        : check in -> check out, nights, guests
//   Contact     : phone (tap = call), email (tap = mail), location
//   Lead info   : created from, attempted by, follow up, remark
//   More details: every answer in other_details
//
// A card is shown only when it has something to show.
// Cards use a soft shadow, not a hard border (skills/emil-design-eng).
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/make_call_dialog.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class LeadsDetailsOverviewContent extends StatelessWidget {
  final LeadModel lead;

  const LeadsDetailsOverviewContent({super.key, required this.lead});

  /// "number_of_guest" -> "Number Of Guest"
  static String toLabel(String key) => key
      .replaceAll('?', '')
      .replaceAll('_', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  static String _clean(String? value) {
    final text = value?.trim() ?? '';
    return text == 'null' || text == 'undefined' ? '' : text;
  }

  /// "2026-10-12", "2026-10-12T..", "12-10-2026" or "12/10/2026" -> date
  static DateTime? _parseDay(String text) {
    final iso = DateTime.tryParse(text);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);

    final parts = text.split(RegExp(r'[-/]'));
    if (parts.length == 3 && parts[2].length == 4) {
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    return null;
  }

  static String _followUp(String? value) {
    final date = DateTime.tryParse(_clean(value));
    return date == null
        ? _clean(value)
        : DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final subject = _clean(lead.subject);
    final message = _clean(lead.message);
    final checkIn = _clean(lead.checkIn);
    final checkOut = _clean(lead.checkOut);
    final guests = _clean(lead.numberOfGuest);
    final phone = _clean(lead.contact);
    final email = _clean(lead.email);
    final location = _clean(lead.location);
    final source = _clean(lead.createdFrom);
    final assignee = _clean(lead.assignee);
    final followUp = _followUp(lead.followUpDate);
    final remark = _clean(lead.remark);

    final other = [
      for (final e in (lead.otherDetails ?? const {}).entries)
        if (_clean(e.value?.toString()).isNotEmpty)
          MapEntry(toLabel(e.key), _clean(e.value.toString())),
    ];

    final cards = <Widget>[
      if (subject.isNotEmpty || message.isNotEmpty)
        _MessageCard(subject: subject, message: message),

      if (checkIn.isNotEmpty || checkOut.isNotEmpty || guests.isNotEmpty)
        _StayCard(checkIn: checkIn, checkOut: checkOut, guests: guests),

      if (phone.isNotEmpty || email.isNotEmpty || location.isNotEmpty)
        _Card(
          title: 'Contact',
          children: [
            if (phone.isNotEmpty)
              _Row(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: phone,
                action: Icons.call_rounded,
                onTap: () => showMakeCallDialog(context, number: phone),
              ),
            if (email.isNotEmpty)
              _Row(
                icon: Icons.mail_outline_rounded,
                label: 'Email',
                value: email,
                action: Icons.north_east_rounded,
                onTap: () => launchUrl(Uri.parse('mailto:$email')),
              ),
            if (location.isNotEmpty)
              _Row(
                icon: Icons.place_outlined,
                label: 'Location',
                value: location,
              ),
          ],
        ),

      if (source.isNotEmpty ||
          assignee.isNotEmpty ||
          followUp.isNotEmpty ||
          remark.isNotEmpty)
        _Card(
          title: 'Lead info',
          children: [
            if (source.isNotEmpty)
              _Row(
                icon: LeadsStyle.source(source).icon,
                label: 'Created from',
                value: source == 'facebook'
                    ? 'Meta'
                    : LeadsStyle.capitalize(source),
              ),
            if (assignee.isNotEmpty)
              _Row(
                icon: Icons.person_outline_rounded,
                label: 'Attempted by',
                value: assignee,
              ),
            if (followUp.isNotEmpty)
              _Row(
                icon: Icons.event_outlined,
                label: 'Follow up',
                value: followUp,
              ),
            if (remark.isNotEmpty)
              _Row(
                icon: Icons.edit_note_rounded,
                label: 'Remark',
                value: remark,
              ),
          ],
        ),

      if (other.isNotEmpty)
        _Card(
          title: 'More details',
          children: [
            for (final e in other) _KeyValue(label: e.key, value: e.value),
          ],
        ),
    ];

    if (cards.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            'No more details for this lead.',
            style: TextStyle(color: LeadsPalette(context).subText),
          ),
        ),
      );
    }

    // the tab is opened occasionally -> cards cascade in (50 ms apart)
    return Column(
      children: [
        for (var i = 0; i < cards.length; i++)
          FadeSlideIn(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: cards[i],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// CARD SHELL (soft shadow in light, hairline border in dark)
// ============================================================

class _Card extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Card({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: p.subText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Icon · label / value · optional action on the right
class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final IconData? action;
  final VoidCallback? onTap;

  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.action,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Icon(icon, size: 19, color: p.subText),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: p.subText, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (action != null)
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.tint(p.primary),
                shape: BoxShape.circle,
              ),
              child: Icon(action, size: 17, color: p.accent),
            ),
        ],
      ),
    );

    if (onTap == null) return row;

    return PressScale(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// Plain label : value line (form answers)
class _KeyValue extends StatelessWidget {
  final String label;
  final String value;

  const _KeyValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: p.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MESSAGE (quote with an accent bar)
// ============================================================

class _MessageCard extends StatelessWidget {
  final String subject;
  final String message;

  const _MessageCard({required this.subject, required this.message});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Container(
      width: double.infinity,
      decoration: p.softCard,
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: p.primary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          size: 20,
                          color: p.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            subject.isNotEmpty ? subject : 'Message',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (message.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        message,
                        style: TextStyle(
                          color: p.text.withValues(alpha: 0.8),
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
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
// STAY (check in -> check out, nights, guests)
// ============================================================

class _StayCard extends StatelessWidget {
  final String checkIn;
  final String checkOut;
  final String guests;

  const _StayCard({
    required this.checkIn,
    required this.checkOut,
    required this.guests,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    final inDay = LeadsDetailsOverviewContent._parseDay(checkIn);
    final outDay = LeadsDetailsOverviewContent._parseDay(checkOut);
    final nights = inDay != null && outDay != null
        ? outDay.difference(inDay).inDays
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STAY',
            style: TextStyle(
              color: p.subText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _day(p, 'Check in', checkIn, inDay)),
              Column(
                children: [
                  Icon(Icons.arrow_forward_rounded, size: 18, color: p.subText),
                  if (nights != null && nights > 0)
                    Text(
                      '$nights night${nights == 1 ? '' : 's'}',
                      style: TextStyle(color: p.subText, fontSize: 11),
                    ),
                ],
              ),
              Expanded(
                child: _day(p, 'Check out', checkOut, outDay, end: true),
              ),
            ],
          ),
          if (guests.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.tint(p.primary),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.group_outlined, size: 15, color: p.accent),
                  const SizedBox(width: 6),
                  Text(
                    '$guests guest${guests == '1' ? '' : 's'}',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _day(
    LeadsPalette p,
    String label,
    String raw,
    DateTime? day, {
    bool end = false,
  }) {
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.subText, fontSize: 11.5)),
        const SizedBox(height: 4),
        Text(
          day == null
              ? (raw.isEmpty ? '-' : raw)
              : DateFormat('dd MMM').format(day),
          style: TextStyle(
            color: p.text,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        if (day != null)
          Text(
            DateFormat('EEE, yyyy').format(day),
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
      ],
    );
  }
}
