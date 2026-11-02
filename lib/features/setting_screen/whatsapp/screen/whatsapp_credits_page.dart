// ============================================================
// WHATSAPP CREDITS PAGE  (Settings > WhatsApp > Credits & Usage)
// web: Channels/Whatsapp/components/WhatsAppCredits/WhatsAppCreditsCard.jsx
//
//   header : wallet icon, "Credits & usage", Refresh, Add credits
//   tabs   : Overview | Transactions (segmented, thumb slides)
//   body   : Overview      -> widgets/credits_overview.dart
//            Transactions  -> widgets/credits_transactions.dart
//   Add credits -> widgets/credits_add_sheet.dart (Razorpay)
//
// The data is in WhatsappCreditsController. Pull down = refresh.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/whatsapp_credits_controller.dart';
import 'widgets/credits_add_sheet.dart';
import 'widgets/credits_overview.dart';
import 'widgets/credits_transactions.dart';

const _green = Color(0xFF16A34A);

class WhatsappCreditsPage extends StatelessWidget {
  const WhatsappCreditsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(WhatsappCreditsController());

    return TResponsiveBuilder(
      builder: (context, r) {
        return RefreshIndicator(
          onRefresh: () async {
            await controller.loadBilling();
            await controller.loadTransactions(page: 1);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(r.pagePadding),
            child: TCenteredContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(controller: controller),
                  const SizedBox(height: 14),
                  _CreditsTabs(controller: controller),
                  const SizedBox(height: 14),
                  Obx(() {
                    if (controller.selectedTab.value == CreditsTab.overview) {
                      return CreditsOverview(controller: controller, r: r);
                    }
                    return CreditsTransactions(controller: controller, r: r);
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Wallet icon + title + Refresh + Add credits
class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final WhatsappCreditsController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    final refresh = Obx(
      () => AppIconButton(
        icon: Icons.refresh_rounded,
        tooltip: 'Refresh',
        variant: AppIconButtonVariant.tonal,
        color: p.subText,
        size: 40,
        onPressed: controller.isBillingLoading.value
            ? null
            : () {
                controller.loadBilling();
                controller.loadTransactions(page: 1);
              },
      ),
    );

    Widget add({bool expand = false}) => Obx(
      () => AppButton(
        label: 'Add credits',
        icon: Icons.add_rounded,
        size: AppButtonSize.small,
        color: _green,
        expand: expand,
        loading: controller.isPaying.value,
        onPressed: () => showAddCreditsSheet(context, controller),
      ),
    );

    final title = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _green.withValues(alpha: p.isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            color: _green,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Credits & usage',
                style: TextStyle(
                  color: p.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Your WhatsApp wallet pays for the messages Meta charges for.',
                maxLines: 2,
                style: TextStyle(color: p.subText, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );

    // phone: buttons under the title; wider: all in one row
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 560
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: add(expand: true)),
                    const SizedBox(width: 8),
                    refresh,
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 8),
                refresh,
                const SizedBox(width: 8),
                add(),
              ],
            ),
    );
  }
}

/// Overview | Transactions - segmented, the thumb slides (200 ms kEaseOut)
class _CreditsTabs extends StatelessWidget {
  const _CreditsTabs({required this.controller});

  final WhatsappCreditsController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const tabs = CreditsTab.values;

    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.border.withValues(alpha: p.isDark ? 0.6 : 0.7),
        borderRadius: BorderRadius.circular(13),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / tabs.length;

          return Obx(() {
            final selected = controller.selectedTab.value;

            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  curve: kEaseOut,
                  left: w * tabs.indexOf(selected),
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final tab in tabs)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: tab == selected,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (tab == selected) return;
                              HapticFeedback.selectionClick();
                              controller.selectedTab.value = tab;
                            },
                            child: Center(
                              child: Text(
                                tab.label,
                                style: TextStyle(
                                  color: tab == selected ? p.text : p.subText,
                                  fontSize: 13.5,
                                  fontWeight: tab == selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          });
        },
      ),
    );
  }
}
