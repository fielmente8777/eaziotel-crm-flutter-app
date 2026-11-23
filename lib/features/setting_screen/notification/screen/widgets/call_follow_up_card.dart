// ============================================================
// MISSED-CALL FOLLOW-UP  (web: Notification/components/CallFollowUp.jsx)
// One WhatsApp template per call outcome: not answered, missed, busy.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../../whatsapp/message_templates/screen/widgets/template_preview.dart';
import '../../controller/notification_setting_controller.dart';
import '../../models/notification_settings.dart';
import 'notify_ui.dart';

class CallFollowUpCard extends StatelessWidget {
  const CallFollowUpCard({super.key, required this.controller});

  final NotificationSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final draft = controller.draft.value!;
      final disabled = !controller.whatsappEnabled.value;
      final names = controller.templates.map((t) => t.name!).toList();
      final open = draft.callEnabled && !disabled;

      return NotifyCard(
        icon: Icons.phone_missed_outlined,
        title: 'Missed-call follow-up',
        description:
            'Message the caller on WhatsApp when you could not take their call.',
        action: NotifySwitch(
          value: draft.callEnabled,
          onChanged: disabled ? null : controller.setCallEnabled,
        ),
        footer: names.isNotEmpty
            ? 'Choose one WhatsApp template for each call outcome.'
            : 'No WhatsApp templates yet. Create one under Settings → WhatsApp.',
        child: !open
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.inner,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  disabled
                      ? 'Turn on WhatsApp alerts above to send follow-up messages.'
                      : 'Off. Turn it on to choose the message sent for each call outcome.',
                  style: TextStyle(color: p.subText, fontSize: 13),
                ),
              )
            : LayoutBuilder(
                builder: (context, box) {
                  final boxes = [
                    for (var i = 0; i < CallStatus.all.length; i++)
                      _StatusBox(
                        index: i,
                        status: CallStatus.all[i],
                        followUp: draft.calls[CallStatus.all[i].key]!,
                        names: names,
                        controller: controller,
                      ),
                  ];
                  if (box.maxWidth < 760) {
                    return Column(
                      children: [
                        for (final b in boxes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: b,
                          ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < boxes.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: boxes[i]),
                      ],
                    ],
                  );
                },
              ),
      );
    });
  }
}

class _StatusBox extends StatelessWidget {
  const _StatusBox({
    required this.index,
    required this.status,
    required this.followUp,
    required this.names,
    required this.controller,
  });

  final int index;
  final CallStatus status;
  final CallFollowUp followUp;
  final List<String> names;
  final NotificationSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final name = followUp.templateName;
    final template = name.isEmpty ? null : controller.templateNamed(name);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.inner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.card,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                status.label.toUpperCase(),
                style: TextStyle(
                  color: p.subText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NotifySelect(
            text: name,
            placeholder: names.isEmpty
                ? 'No templates yet'
                : 'Choose a template',
            onTap: names.isEmpty
                ? null
                : () async {
                    final picked = await _pickTemplate(context, names, name);
                    if (picked != null) {
                      controller.setCallTemplate(status.key, picked);
                    }
                  },
          ),
          const SizedBox(height: 10),
          if (template != null)
            TemplatePreview.ofTemplate(template)
          else if (name.isNotEmpty && !controller.whatsappLoading.value)
            Text(
              '“$name” is no longer available. Choose another template.',
              style: const TextStyle(color: Color(0xFFD97706), fontSize: 12),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Text(
                'The message preview appears here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

Future<String?> _pickTemplate(
  BuildContext context,
  List<String> names,
  String current,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (sheet) {
      final p = SettingPalette(sheet);
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * .75,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Choose a template',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: names.length,
                  itemBuilder: (_, i) {
                    final selected = names[i] == current;
                    return ListTile(
                      title: Text(
                        names[i],
                        style: TextStyle(
                          color: p.text,
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_rounded, color: p.primary)
                          : null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(sheet, names[i]);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
