// ============================================================
// TRAIN YOUR AI  (Drawer > AI Assistant > AI training)
// Web: pages/AiTraining/AiTrainingPage.jsx
//   Chat rules | Flagged replies (count) | Voice AI   + pull to refresh
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/ai_training_controller.dart';
import '../services/ai_training_service.dart';
import 'widgets/ai_common.dart';
import 'widgets/ai_training_cards.dart';
import 'widgets/rules_list.dart';

class AiTrainingScreen extends StatefulWidget {
  const AiTrainingScreen({super.key});

  @override
  State<AiTrainingScreen> createState() => _AiTrainingScreenState();
}

class _AiTrainingScreenState extends State<AiTrainingScreen> {
  late final AiTrainingController controller = Get.put(AiTrainingController());

  @override
  void dispose() {
    Get.delete<AiTrainingController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Train your AI'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Obx(
            () => _Tabs(
              selected: controller.tab.value,
              flaggedCount: controller.flagged.length,
              onSelect: (i) {
                HapticFeedback.selectionClick();
                controller.tab.value = i;
              },
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          final tab = controller.tab.value;

          final Widget body = switch (tab) {
            0 => RulesList(
              controller: controller,
              kind: AiRuleKind.chat,
              emptyTitle: 'No chat rules yet',
              intro:
                  'Rules that shape how your AI replies on WhatsApp and on '
                  "your website chat: tone, policy, what not to say. "
                  "Turned-off rules stay saved but don't apply.",
            ),
            1 => _FlaggedTab(controller: controller),
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VoiceSettingsCard(controller: controller),
                const SizedBox(height: 20),
                RulesList(
                  controller: controller,
                  kind: AiRuleKind.voice,
                  emptyTitle: 'No voice rules yet',
                  intro:
                      'Rules for phone calls only, e.g. how to greet callers '
                      "or when to transfer to staff. Your chat rules don't "
                      'apply to calls.',
                ),
              ],
            ),
          };

          return RefreshIndicator(
            onRefresh: controller.loadAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: FadeSwitch(
                      child: KeyedSubtree(key: ValueKey(tab), child: body),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
      backgroundColor: p.inner,
    );
  }
}

// ============================================================
// TABS
// ============================================================

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.flaggedCount,
    required this.onSelect,
  });

  final int selected;
  final int flaggedCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const labels = ['Chat rules', 'Flagged replies', 'Voice AI'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PressScale(
                child: GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: kEaseOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected == i ? p.primary : p.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: selected == i ? p.primary : p.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          labels[i],
                          style: TextStyle(
                            color: selected == i ? Colors.white : p.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (i == 1 && flaggedCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: selected == i
                                  ? Colors.white.withValues(alpha: .25)
                                  : Colors.orange.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$flaggedCount',
                              style: TextStyle(
                                color: selected == i
                                    ? Colors.white
                                    : Colors.orange.shade800,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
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
// FLAGGED REPLIES TAB
// ============================================================

class _FlaggedTab extends StatelessWidget {
  const _FlaggedTab({required this.controller});

  final AiTrainingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final items = controller.flagged;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Corrections flagged from real conversations. Approving one adds '
            'it straight to Chat rules — nothing here goes live until you '
            'approve it.',
            style: TextStyle(color: p.subText, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 14),
          if (controller.isFlaggedLoading.value && items.isEmpty)
            const AiStateView.loading()
          else if (controller.flaggedError.value != null && items.isEmpty)
            AiStateView.error(
              message: controller.flaggedError.value!,
              onRetry: controller.loadFlagged,
            )
          else if (items.isEmpty)
            const AiStateView.empty(
              icon: Icons.thumb_up_alt_outlined,
              title: 'Nothing flagged right now',
            )
          else
            for (final item in items)
              FlaggedReplyCard(
                key: ValueKey(item.id),
                item: item,
                controller: controller,
              ),
        ],
      );
    });
  }
}
