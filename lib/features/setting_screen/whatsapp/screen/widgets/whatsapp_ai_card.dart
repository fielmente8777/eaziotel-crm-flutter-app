// ============================================================
// AI REPLIES CARD  (web: Channels/Whatsapp/components/AIConfigurationCard.jsx)
//
// "AI replies": let the AI answer guests on WhatsApp during chosen hours.
//   header : icon + title + description + switch
//   on     : From / To time tiles (tap = time picker) + "The AI replies from
//            9:30 AM to 6:00 PM (India time)."
//   off    : "AI replies are off. Your team answers every message."
//   Save   : controller.saveAiConfiguration (end must be after start)
//
// Motion (skills/skills): on / off content crossfades (FadeSwitch), time
// tiles press scale. Data: controller.aiEnabled / aiFrom / aiTo.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_setting_controller.dart';

const _violet = Color(0xFF8B5CF6);

class WhatsappAiCard extends StatelessWidget {
  const WhatsappAiCard({super.key, required this.controller, required this.r});

  final WhatsappSettingController controller;
  final TResponsive r;

  Future<void> _pick(BuildContext context, Rx<TimeOfDay> time) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time.value,
    );
    if (picked != null) time.value = picked;
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      decoration: p.softCard,
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final enabled = controller.aiEnabled.value;
        final from = controller.aiFrom.value;
        final to = controller.aiTo.value;
        final saving = controller.isSavingAi.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- header ----------
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _violet.withValues(alpha: p.isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: _violet,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI replies',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Let the AI answer guests on WhatsApp during the hours you choose.',
                        style: TextStyle(color: p.subText, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: enabled,
                  activeTrackColor: _violet,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    controller.aiEnabled.value = v;
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ---------- hours / off text ----------
            FadeSwitch(
              child: enabled
                  ? Column(
                      key: const ValueKey('on'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _TimeTile(
                                label: 'From',
                                value: from.format(context),
                                onTap: () => _pick(context, controller.aiFrom),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: p.subText,
                              ),
                            ),
                            Expanded(
                              child: _TimeTile(
                                label: 'To',
                                value: to.format(context),
                                onTap: () => _pick(context, controller.aiTo),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            style: TextStyle(color: p.subText, fontSize: 12.5),
                            children: [
                              const TextSpan(text: 'The AI replies from '),
                              TextSpan(
                                text: from.format(context),
                                style: TextStyle(
                                  color: p.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(text: ' to '),
                              TextSpan(
                                text: to.format(context),
                                style: TextStyle(
                                  color: p.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(text: ' (India time).'),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Container(
                      key: const ValueKey('off'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.inner,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.support_agent_rounded,
                            size: 18,
                            color: p.subText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'AI replies are off. Your team answers every message.',
                              style: TextStyle(
                                color: p.subText,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Save',
                icon: Icons.check_rounded,
                size: AppButtonSize.small,
                color: _violet,
                loading: saving,
                onPressed: controller.saveAiConfiguration,
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: p.subText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        PressScale(
          child: Material(
            color: p.inner,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 18, color: _violet),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        value,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
