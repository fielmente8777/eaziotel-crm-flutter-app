// ============================================================
// WHATSAPP CHAT -> LEAD UPDATE CONTROLS (inside the ⋮ sheet)
//
// Same look as the Lead Details "Update lead" sheet:
//   STAGE          : one-tap pills in each stage's colour
//   ATTEMPTED BY   : team members as avatar chips (scrolls sideways)
//   TURN AWAY CODE : small one-tap chips
//   FOLLOW UP      : tile with the date -> date + time picker
//
// Same controller calls as the old dropdowns
// (WhatsappLeadFilterController). Selection is live from its obs.
//
// Motion (skills/skills): selected chip fills in 200 ms kEaseOut,
// press scale 0.97, selection haptic.
// ============================================================

import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/dashboard_screen/models/ProfileMembersModel.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/whatsapp/controller/whatsapp_lead_filter_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class WhatsappLeadFilterWidget extends StatelessWidget {
  final WhatsappLeadFilterController controller;
  final String? status;
  final String? assignedTo;

  const WhatsappLeadFilterWidget({
    super.key,
    required this.controller,
    required this.status,
    this.assignedTo,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    final List<UserModel> users =
        (controller.dashboardController.userNameResponse()?.data ?? [])
            .where((u) => (u.displayName?.trim() ?? '').isNotEmpty)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------- STAGE ----------
        _title(p, 'STAGE', Icons.flag_outlined),
        Obx(() {
          final current = stageValue(
            controller.selectedStage.value.trim().isNotEmpty
                ? controller.selectedStage.value
                : (status ?? ''),
          );

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final stage in controller.stageList)
                _Pill(
                  label: stage.label,
                  color: LeadsStyle.stage(stage.label),
                  selected: stage.value == current,
                  dot: true,
                  // a follow-up round needs a date: the picker opens and
                  // saves round + date together (cancel = nothing changes)
                  onTap: () => isFollowUpStage(stage.value)
                      ? controller.selectFollowUpDateTime(
                          context,
                          stage: stage.value,
                        )
                      : controller.onStageChanged(stage.value),
                ),
            ],
          );
        }),

        const SizedBox(height: 22),

        // ---------- ATTEMPTED BY ----------
        _title(p, 'ATTEMPTED BY', Icons.person_outline_rounded),
        if (users.isEmpty)
          Text(
            'No team members found.',
            style: TextStyle(color: p.subText, fontSize: 13),
          )
        else
          SizedBox(
            height: 44,
            child: Obx(() {
              final picked = controller.selectedAttemptedBy.value.trim();
              final current = picked.isNotEmpty
                  ? picked
                  : (assignedTo?.trim() ?? '');

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final user = users[i];
                  final name = user.displayName!.trim();

                  return _Pill(
                    label: name,
                    color: LeadsStyle.avatar(name),
                    selected: name == current,
                    avatar: name[0].toUpperCase(),
                    onTap: () => controller.onAttemptedByChanged(user),
                  );
                },
              );
            }),
          ),

        const SizedBox(height: 22),

        // ---------- TURN AWAY CODE ----------
        _title(p, 'TURN AWAY CODE', Icons.block_outlined),
        Obx(() {
          final current = controller.selectedTurnAwayCode.value.trim();

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final code in controller.turnAwayCodeList)
                _Pill(
                  label: code,
                  color: const Color(0xFFEF4444),
                  selected: code == current,
                  onTap: () => controller.onTurnAwayCodeChanged(code),
                ),
            ],
          );
        }),

        const SizedBox(height: 22),

        // ---------- FOLLOW UP ----------
        _title(p, 'FOLLOW UP', Icons.event_outlined),
        _followUpTile(context, p),
      ],
    );
  }

  Widget _title(LeadsPalette p, String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 15, color: p.subText),
          const SizedBox(width: 6),
          Text(text, style: p.sectionTitle),
        ],
      ),
    );
  }

  Widget _followUpTile(BuildContext context, LeadsPalette p) {
    return Obx(() {
      final date = controller.selectedFollowUpDate.value?.toLocal();

      return PressScale(
        child: Material(
          color: date != null ? p.tint(p.primary) : p.inner,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => controller.selectFollowUpDateTime(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: date != null ? p.tintBorder(p.primary) : p.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.tint(p.primary),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      size: 19,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          date == null
                              ? 'Set a follow up'
                              : DateFormat('EEE, dd MMM yyyy').format(date),
                          style: TextStyle(
                            color: p.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          date == null
                              ? 'Pick a date and time to call back'
                              : DateFormat('hh:mm a').format(date),
                          style: TextStyle(color: p.subText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    date == null
                        ? Icons.add_rounded
                        : Icons.edit_calendar_outlined,
                    size: 20,
                    color: p.accent,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// One-tap chip: tinted when selected (in its own colour), with an
/// optional coloured dot (stage) or letter avatar (team member)
class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final bool dot;
  final String? avatar;

  const _Pill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.dot = false,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: EdgeInsets.fromLTRB(avatar != null ? 4 : 12, 7, 12, 7),
            decoration: BoxDecoration(
              color: selected ? p.tint(color) : p.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? color : p.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avatar != null) ...[
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: color,
                    child: Text(
                      avatar!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else if (dot) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? p.onTint(color) : p.text,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                // a tick slides in on the selected one
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: kEaseOut,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: p.onTint(color),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
