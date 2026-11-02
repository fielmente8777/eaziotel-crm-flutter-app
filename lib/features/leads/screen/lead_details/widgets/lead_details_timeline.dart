// ============================================================
// LEAD TIMELINE TAB
//   Newest first: every note (live from LeadDetailsNotesController, so a
//   note added in the Notes tab shows here at once), then "Lead created".
//   A rail with dots on the left, a soft card per event (same style as
//   Overview / Notes).
// ============================================================

import 'package:eazotel/features/leads/controller/lead_notes_api_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_notes.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LeadDetailsTimelineScreen extends StatelessWidget {
  final LeadModel lead;

  const LeadDetailsTimelineScreen({super.key, required this.lead});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Obx(() {
      final notes = Get.isRegistered<LeadDetailsNotesController>()
          ? Get.find<LeadDetailsNotesController>().notes.toList()
          : (lead.notes ?? <LeadNoteModel>[]);

      final source = (lead.createdFrom ?? '').trim();

      final events = <_Event>[
        for (final note in notes.reversed)
          _Event(
            icon: LeadDetailsNoteScreen.sourceOf(note.activitySource).$2,
            color: p.primary,
            title:
                '${LeadDetailsNoteScreen.sourceOf(note.activitySource).$1} note added',
            time: LeadDetailsNoteScreen.formatDate(note.createdAt),
            body: note.message?.trim() ?? '',
          ),
        _Event(
          icon: Icons.auto_awesome_rounded,
          color: const Color(0xFF16A34A),
          title:
              'Lead created via ${source.isEmpty ? 'Website' : LeadsStyle.capitalize(source)}',
          time: LeadDetailsNoteScreen.formatDate(
            lead.createdAtDate ?? lead.createdAt,
          ),
          body: 'Lead entered the CRM.',
        ),
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ACTIVITY (${events.length})', style: p.sectionTitle),
          const SizedBox(height: 12),
          for (var i = 0; i < events.length; i++)
            _TimelineRow(event: events[i], isLast: i == events.length - 1),
        ],
      );
    });
  }
}

class _Event {
  final IconData icon;
  final Color color;
  final String title;
  final String time;
  final String body;

  const _Event({
    required this.icon,
    required this.color,
    required this.title,
    required this.time,
    required this.body,
  });
}

class _TimelineRow extends StatelessWidget {
  final _Event event;
  final bool isLast;

  const _TimelineRow({required this.event, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---------- rail: dot + line down to the next event ----------
          SizedBox(
            width: 36,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: p.tint(event.color),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.tintBorder(event.color)),
                  ),
                  child: Icon(
                    event.icon,
                    size: 15,
                    color: p.onTint(event.color),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // ---------- card ----------
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: p.softCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (event.time.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        event.time,
                        style: TextStyle(color: p.subText, fontSize: 11.5),
                      ),
                    ],
                    if (event.body.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        event.body,
                        style: TextStyle(
                          color: p.text.withValues(alpha: 0.85),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
