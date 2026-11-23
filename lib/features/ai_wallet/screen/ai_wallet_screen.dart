// ============================================================
// CREDITS & WALLET  (Drawer > Setup > Credits & Wallet)
// Web: pages/AiWallet/AiWallet.jsx
//   status banner -> balance card -> recharge packages -> history
// Pull down to refresh.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eazotel/features/setting_screen/setting_screen.dart';
import 'package:eazotel/features/setting_screen/controller/setting_controller.dart';
import 'package:eazotel/features/seo/screen/local_seo_screen.dart';

import '../controller/ai_wallet_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import '../services/credit_balances_service.dart';
import 'widgets/credit_balance_summary_card.dart';
import 'widgets/recharge_packages.dart';
import 'widgets/transaction_list.dart';
import 'widgets/wallet_balance_card.dart';

class AiWalletScreen extends StatefulWidget {
  const AiWalletScreen({super.key});

  @override
  State<AiWalletScreen> createState() => _AiWalletScreenState();
}

class _AiWalletScreenState extends State<AiWalletScreen> {
  late final AiWalletController controller = Get.put(AiWalletController());
  int _creditRefreshVersion = 0;

  Future<void> _refreshAll() async {
    setState(() => _creditRefreshVersion++);
    await controller.refreshAll();
  }

  Future<void> _openSettings(SettingTab tab) async {
    await openSettings<void>(tab: tab);
    if (mounted) await _refreshAll();
  }

  /// "Recharge" on the balance card scrolls here
  final _packagesKey = GlobalKey();

  @override
  void dispose() {
    Get.delete<AiWalletController>();
    super.dispose();
  }

  void _scrollToPackages() {
    final target = _packagesKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: kEaseOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? TAppColors.darkBackground
          : TAppColors.lightBackground,
      appBar: AppBar(title: const Text('Credits & Wallet')),
      body: SafeArea(
        child: Obx(() {
          final data = controller.data.value;
          final hid = Get.isRegistered<DashboardController>()
              ? Get.find<DashboardController>().selectedHotelId.value
              : '';

          Widget body;
          if (data == null && controller.isLoading.value) {
            body = const _Loading();
          } else if (data == null) {
            body = _Error(
              message: controller.error.value ?? "Couldn't load your wallet.",
              onRetry: controller.loadWallet,
            );
          } else {
            final wallet = data.wallet;
            final suspended = wallet.isSuspended;

            final sections = <Widget>[
              if (data.isPreview)
                _Error(
                  message:
                      'Demo preview — sample balance and packages from the web dashboard. '
                      'Live AI credits are unavailable. Recharges are disabled.',
                  onRetry: controller.loadWallet,
                  retryLabel: 'Check live wallet',
                ),
              if (controller.error.value != null)
                _Error(
                  message:
                      'Showing the last loaded balance. ${controller.error.value}',
                  onRetry: controller.loadWallet,
                ),
              if (suspended)
                const WalletSuspendedNote()
              else if (!data.isPreview)
                CreditStatusBanner(
                  state: data.state,
                  balance: wallet.availableCredits,
                  onRecharge: _scrollToPackages,
                ),
              WalletBalanceCard(
                wallet: wallet,
                isPreview: data.isPreview,
                onRecharge: controller.canRecharge ? _scrollToPackages : null,
              ),
              if (!suspended)
                _Section(
                  key: _packagesKey,
                  title: data.isPreview
                      ? 'Recharge packages · Demo'
                      : 'Recharge packages',
                  subtitle: data.isPreview
                      ? 'Preview only. Live packages will load when available.'
                      : 'Credits never expire',
                  child: RechargePackages(
                    packages: data.packages,
                    enabled: controller.canRecharge,
                    payingPackageId: controller.payingPackageId.value,
                    onRecharge: controller.recharge,
                  ),
                ),
            ];

            body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < sections.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: FadeSlideIn(index: i, child: sections[i]),
                  ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CreditBalanceSummaryCard(
                          key: ValueKey('whatsapp-$hid'),
                          title: 'WhatsApp',
                          icon: Icons.chat_outlined,
                          refreshVersion: _creditRefreshVersion,
                          load: () => CreditBalancesService.whatsapp(hid),
                          actionLabel: 'WhatsApp settings',
                          onOpen: () => _openSettings(SettingTab.whatsapp),
                          unavailableMessage:
                              'WhatsApp balance unavailable. Check your connection in Settings or try again.',
                        ),
                        CreditBalanceSummaryCard(
                          key: ValueKey('calls-$hid'),
                          title: 'Calls (Exotel)',
                          icon: Icons.phone_outlined,
                          refreshVersion: _creditRefreshVersion,
                          load: CreditBalancesService.calls,
                          actionLabel: 'Manage Exotel',
                          onOpen: () => _openSettings(SettingTab.integration),
                        ),
                        CreditBalanceSummaryCard(
                          key: ValueKey('seo-$hid'),
                          title: 'SEO credits',
                          icon: Icons.search,
                          refreshVersion: _creditRefreshVersion,
                          load: CreditBalancesService.seo,
                          actionLabel: 'Open SEO',
                          onOpen: () => Get.to(() => const LocalSeoScreen()),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'AI credits',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        body,
                        const SizedBox(height: 16),
                        _Section(
                          title: 'Transaction history',
                          child: _History(controller: controller),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ============================================================
// PIECES
// ============================================================

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            color: isDark ? TAppColors.darkText : TAppColors.lightText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: TextStyle(
              color: isDark
                  ? TAppColors.darkSecondaryText
                  : TAppColors.lightSecondaryText,
              fontSize: 12.5,
            ),
          ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.controller});

  final AiWalletController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isTxLoading.value && controller.transactions.isEmpty) {
        return const _Block(height: 180);
      }
      final error = controller.txError.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null)
            _Error(message: error, onRetry: controller.retryTransactions),
          if (controller.transactions.isNotEmpty || error == null)
            TransactionList(
              items: controller.transactions,
              hasMore: controller.hasMoreTransactions,
              loadingMore: controller.isTxLoadingMore.value,
              onLoadMore: controller.loadTransactions,
            ),
        ],
      );
    });
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _Block(height: 76),
        SizedBox(height: 16),
        _Block(height: 230),
        SizedBox(height: 16),
        _Block(height: 200),
      ],
    );
  }
}

/// Grey placeholder while loading
class _Block extends StatelessWidget {
  const _Block({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Try again',
  });

  final String message;
  final Future<void> Function() onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: TextStyle(
                color: isDark ? TAppColors.darkText : TAppColors.lightText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 14),
            AppButton(
              label: retryLabel,
              icon: Icons.refresh_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
