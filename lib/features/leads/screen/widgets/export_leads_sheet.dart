// ============================================================
// EXPORT LEADS SHEET (Leads header; web ExportLeadsDialog.jsx)
//   step 1: which period -> Send code
//   step 2: code from WhatsApp -> Verify and export -> save the CSV
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/leads/controller/lead_export_controller.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_form_parts.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

Future<void> showExportLeadsSheet(
  BuildContext context, {
  required List<String> sources,
  required List<String> stages,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    builder: (_) => _ExportLeadsSheet(sources: sources, stages: stages),
  );
}

class _ExportLeadsSheet extends StatefulWidget {
  const _ExportLeadsSheet({required this.sources, required this.stages});

  final List<String> sources;
  final List<String> stages;

  @override
  State<_ExportLeadsSheet> createState() => _ExportLeadsSheetState();
}

class _ExportLeadsSheetState extends State<_ExportLeadsSheet> {
  final _tag = 'export-leads-${DateTime.now().microsecondsSinceEpoch}';
  late final LeadExportController c = Get.put(
    LeadExportController(sources: widget.sources, stages: widget.stages),
    tag: _tag,
  );

  @override
  void dispose() {
    Get.delete<LeadExportController>(tag: _tag);
    super.dispose();
  }

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: today,
      initialDateRange: c.customDates.value,
      saveText: 'Done',
    );
    if (range != null) c.customDates.value = range;
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    final done = await c.verifyAndExport();
    if (done && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LeadSheetHeader(
              icon: Icons.download_rounded,
              overline: 'LEADS',
              title: 'Export leads',
              onClose: () => Navigator.pop(context),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + media.padding.bottom,
              ),
              child: Obx(
                () => FadeSwitch(
                  child: c.step.value == ExportStep.range
                      ? _rangeStep(p)
                      : _otpStep(p),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rangeStep(LeadsPalette p) {
    final selected = c.range.value;
    final dates = c.customDates.value;
    final day = DateFormat('d MMM yyyy');
    final filtered = widget.sources.isNotEmpty || widget.stages.isNotEmpty;

    return Column(
      key: const ValueKey('range'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Choose which leads to export.',
          style: TextStyle(color: p.subText, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in ExportRange.values)
              ChoiceChip(
                label: Text(option.label),
                selected: selected == option,
                onSelected: (_) {
                  c.range.value = option;
                  if (option == ExportRange.custom && dates == null) {
                    _pickDates();
                  }
                },
              ),
          ],
        ),
        if (selected == ExportRange.custom) ...[
          const SizedBox(height: 10),
          AppButton(
            label: dates == null
                ? 'Select dates'
                : '${day.format(dates.start)} → ${day.format(dates.end)}',
            icon: Icons.date_range_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: _pickDates,
          ),
        ],
        if (filtered) ...[
          const SizedBox(height: 10),
          Text(
            'The source and stage filters you applied are used too.',
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
        ],
        const SizedBox(height: 16),
        AppButton(
          label: 'Send code',
          expand: true,
          loading: c.sending.value,
          onPressed: c.canSend ? c.sendCode : null,
        ),
      ],
    );
  }

  Widget _otpStep(LeadsPalette p) {
    final busy = c.verifying.value;

    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter the code sent to your WhatsApp to confirm this export.',
          style: TextStyle(color: p.subText, fontSize: 13),
        ),
        const SizedBox(height: 12),
        LeadFormInput(
          label: 'One-time code',
          controller: c.otpField,
          icon: Icons.lock_outline_rounded,
          keyboard: TextInputType.number,
          maxLength: 6,
          formatters: [FilteringTextInputFormatter.digitsOnly],
          errorText: c.otpError.value,
          autofocus: true,
        ),
        const SizedBox(height: 14),
        AppButton(
          label: 'Verify and export',
          expand: true,
          loading: busy,
          onPressed: c.otpText.value.isEmpty ? null : _verify,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            AppButton(
              label: 'Back',
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              onPressed: busy ? null : () => c.step.value = ExportStep.range,
            ),
            const Spacer(),
            AppButton(
              label: 'Resend code',
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              loading: c.sending.value,
              onPressed: busy ? null : c.sendCode,
            ),
          ],
        ),
      ],
    );
  }
}
