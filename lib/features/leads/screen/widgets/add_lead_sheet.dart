// ============================================================
// ADD LEAD SHEET (Leads header; web AddLeadDialog.jsx)
//   CONTACT : name*, phone*, email
//   LEAD    : source, stage, campaign
//   STAY    : check-in -> check-out, guests (optional)
//   NOTES   : written in place, tap one to edit
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/controller/add_lead_controller.dart';
import 'package:eazotel/features/leads/models/lead_form_options.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_details_notes.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_form_parts.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

Future<void> showAddLeadSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    builder: (_) => const _AddLeadSheet(),
  );
}

class _AddLeadSheet extends StatefulWidget {
  const _AddLeadSheet();

  @override
  State<_AddLeadSheet> createState() => _AddLeadSheetState();
}

class _AddLeadSheetState extends State<_AddLeadSheet> {
  // unique per open: a quick re-open never gets the closing sheet's controller
  final _tag = 'add-lead-${DateTime.now().microsecondsSinceEpoch}';
  late final AddLeadController c = Get.put(AddLeadController(), tag: _tag);

  @override
  void dispose() {
    Get.delete<AddLeadController>(tag: _tag);
    super.dispose();
  }

  Future<void> _pickStay() async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final from = c.checkIn.value;
    final to = c.checkOut.value;

    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 3, 12, 31),
      initialDateRange: from != null && to != null
          ? DateTimeRange(start: from, end: to)
          : null,
      helpText: 'Check-in → check-out',
      saveText: 'Done',
    );
    if (range != null) c.setStay(range);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final ok = await c.save();
    if (ok && mounted) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: media.size.height * 0.92,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            LeadSheetHeader(
              icon: Icons.person_add_alt_1_rounded,
              overline: 'NEW LEAD',
              title: 'Add lead',
              onClose: () => Navigator.pop(context),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  FadeSlideIn(index: 0, child: _contact()),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 1, child: _lead()),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 2, child: _stay(p)),
                  const SizedBox(height: 14),
                  FadeSlideIn(index: 3, child: _notes(p)),
                ],
              ),
            ),
            _bottomBar(p),
          ],
        ),
      ),
    );
  }

  Widget _contact() {
    return LeadFormSection(
      title: 'CONTACT',
      icon: Icons.person_outline_rounded,
      child: Obx(
        () => Column(
          children: [
            LeadFormInput(
              label: 'Full name *',
              controller: c.nameField,
              icon: Icons.badge_outlined,
              capitalization: TextCapitalization.words,
              errorText: c.nameError.value,
              autofocus: true,
            ),
            const SizedBox(height: 10),
            LeadFormInput(
              label: 'Phone number *',
              controller: c.phoneField,
              icon: Icons.call_outlined,
              keyboard: TextInputType.phone,
              errorText: c.phoneError.value,
            ),
            const SizedBox(height: 10),
            LeadFormInput(
              label: 'Email',
              controller: c.emailField,
              icon: Icons.mail_outline_rounded,
              keyboard: TextInputType.emailAddress,
              errorText: c.emailError.value,
            ),
          ],
        ),
      ),
    );
  }

  Widget _lead() {
    return LeadFormSection(
      title: 'LEAD',
      icon: Icons.campaign_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Dropdown(
                  label: 'Source',
                  options: leadFormSources,
                  value: c.source,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Dropdown(
                  label: 'Stage',
                  options: leadFormStages,
                  value: c.stage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LeadFormInput(
            label: 'Campaign (optional)',
            controller: c.campaignField,
            icon: Icons.ads_click_rounded,
          ),
        ],
      ),
    );
  }

  Widget _stay(LeadsPalette p) {
    final day = DateFormat('EEE, d MMM');

    return LeadFormSection(
      title: 'STAY · OPTIONAL',
      icon: Icons.calendar_month_outlined,
      child: Column(
        children: [
          Obx(() {
            final from = c.checkIn.value;
            final to = c.checkOut.value;
            final nights = c.nights;

            return PressScale(
              child: Material(
                color: p.inner,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickStay,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      from == null
                          ? 'Select check-in and check-out'
                          : to == null
                          ? '${day.format(from)} → pick the check-out day'
                          : '${day.format(from)} → ${day.format(to)} · '
                                '$nights ${nights == 1 ? 'night' : 'nights'}',
                      style: TextStyle(
                        color: from == null ? p.subText : p.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          LeadFormCounter(
            label: 'Guests',
            icon: Icons.group_outlined,
            value: c.guests,
            max: 99,
          ),
        ],
      ),
    );
  }

  Widget _notes(LeadsPalette p) {
    return Obx(() {
      final editing = c.editingNote.value;
      final notes = c.notes.toList();

      return LeadFormSection(
        title: notes.isEmpty ? 'NOTES' : 'NOTES · ${notes.length}',
        icon: Icons.edit_note_rounded,
        action: editing != null
            ? null
            : AppButton(
                label: 'Add note',
                icon: Icons.add_rounded,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: c.openNote,
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (editing != null) _noteEditor(p, editing),
            if (notes.isEmpty && editing == null)
              Text(
                'No notes yet. Add what the guest asked for, or a follow-up '
                'reminder.',
                style: TextStyle(color: p.subText, fontSize: 13),
              ),
            for (var i = 0; i < notes.length; i++)
              if (i != editing) _noteRow(p, notes[i], i),
          ],
        ),
      );
    });
  }

  Widget _noteEditor(LeadsPalette p, int editing) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in LeadDetailsNoteScreen.sources.entries)
                ChoiceChip(
                  label: Text(entry.value.$1),
                  selected: c.noteActivity.value == entry.key,
                  onSelected: (_) => c.noteActivity.value = entry.key,
                ),
            ],
          ),
          const SizedBox(height: 10),
          LeadFormInput(
            label: 'Write a note…',
            controller: c.noteField,
            maxLines: 3,
            capitalization: TextCapitalization.sentences,
            autofocus: true,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: c.closeNote,
              ),
              const SizedBox(width: 8),
              AppButton(
                label: editing >= 0 ? 'Save note' : 'Add note',
                size: AppButtonSize.small,
                onPressed: c.saveNote,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noteRow(LeadsPalette p, NewLeadNote note, int index) {
    final (label, icon) = LeadDetailsNoteScreen.sourceOf(note.activitySource);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => c.openNote(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: p.subText),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: p.subText, fontSize: 11)),
                  Text(
                    note.message,
                    style: TextStyle(color: p.text, fontSize: 13),
                  ),
                ],
              ),
            ),
            AppIconButton(
              icon: Icons.delete_outline_rounded,
              tooltip: 'Delete note',
              size: 36,
              color: p.subText,
              onPressed: () => c.removeNote(index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(LeadsPalette p) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: Text(
                c.missing.isEmpty
                    ? '* required'
                    : 'Still needed: ${c.missing.join(', ')}',
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            AppButton(
              label: 'Add lead',
              icon: Icons.add_rounded,
              loading: c.saving.value,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.options,
    required this.value,
  });

  final String label;
  final List<(String, String)> options;
  final RxString value;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c),
    );

    return DropdownButtonFormField<String>(
      initialValue: value.value,
      isExpanded: true,
      dropdownColor: p.card,
      style: TextStyle(color: p.text, fontSize: 13.5),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: p.inner,
        labelText: label,
        labelStyle: TextStyle(color: p.subText, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: border(p.border),
        enabledBorder: border(p.border),
        focusedBorder: border(p.primary),
      ),
      items: [
        for (final (text, v) in options)
          DropdownMenuItem(
            value: v,
            child: Text(text, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) value.value = v;
      },
    );
  }
}
