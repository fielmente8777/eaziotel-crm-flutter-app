// ============================================================
// WALLET BALANCE  (web: AiWallet/components/WalletBalance.jsx,
//                  AiCredits/LowCreditBanner.jsx)
//   WalletBalanceCard   : blue card with the balance, used bar, totals
//   CreditStatusBanner  : healthy / low / critical / empty
//   WalletSuspendedNote : AI and recharges are paused
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/ai_wallet_models.dart';

final _credits = NumberFormat.decimalPattern('en_IN');

String formatCredits(int value) => _credits.format(value);

// ============================================================
// BALANCE CARD
// ============================================================

class WalletBalanceCard extends StatelessWidget {
  const WalletBalanceCard({
    super.key,
    required this.wallet,
    this.onRecharge,
    this.isPreview = false,
  });

  final AiWallet wallet;
  final bool isPreview;

  /// null = no Recharge button (suspended wallet)
  final VoidCallback? onRecharge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usedPercent = (wallet.usedShare * 100).round();
    final received = wallet.totalPurchased + wallet.totalAdjustedIn;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF1D4ED8), Color(0xFF3730A3)]
              : const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPreview ? 'Sample credits · Demo' : 'Available credits',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .75),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatCredits(wallet.availableCredits),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (wallet.reservedCredits > 0)
                      Text(
                        '${formatCredits(wallet.reservedCredits)} more held '
                        'for AI requests in progress',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .75),
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (onRecharge != null)
                AppButton(
                  label: 'Recharge',
                  icon: Icons.bolt_rounded,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.tonal,
                  color: Colors.white,
                  onPressed: onRecharge,
                ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: wallet.usedShare,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: .2),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            received == 0
                ? 'No credits added yet'
                : '$usedPercent% of the credits you received are used',
            style: TextStyle(
              color: Colors.white.withValues(alpha: .75),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: Colors.white.withValues(alpha: .15)),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat('Purchased', formatCredits(wallet.totalPurchased)),
              _Stat('Added by Eazotel', formatCredits(wallet.totalAdjustedIn)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat('Used', formatCredits(wallet.totalUsed)),
              _Stat(
                'Last recharge',
                wallet.lastRechargeAt == null
                    ? '—'
                    : DateFormat('d MMM yyyy').format(wallet.lastRechargeAt!),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: .6),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: .5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CREDIT STATUS BANNER
// ============================================================

class CreditStatusBanner extends StatelessWidget {
  const CreditStatusBanner({
    super.key,
    required this.state,
    required this.balance,
    this.onRecharge,
  });

  final CreditState state;
  final int balance;
  final VoidCallback? onRecharge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    final (icon, color, title, message) = switch (state) {
      CreditState.healthy => (
        Icons.check_circle_outline_rounded,
        TAppColors.success,
        'Your AI credits are in good shape',
        'AI services will keep running without interruption.',
      ),
      CreditState.low => (
        Icons.warning_amber_rounded,
        TAppColors.warning,
        'Your AI credits are running low',
        'Recharge your wallet to keep using AI services.',
      ),
      CreditState.critical => (
        Icons.error_outline_rounded,
        TAppColors.error,
        'Your AI credits are almost gone',
        'AI replies and automations will pause soon. Recharge now.',
      ),
      CreditState.empty => (
        Icons.error_outline_rounded,
        TAppColors.error,
        "You're out of AI credits",
        'AI services are paused. Recharge to turn them back on.',
      ),
    };

    final urgent = state == CreditState.critical || state == CreditState.empty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Available: ${formatCredits(balance)} credits',
                      style: TextStyle(color: text, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: TextStyle(color: subText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (state != CreditState.healthy && onRecharge != null) ...[
            const SizedBox(height: 12),
            AppButton(
              label: 'Recharge now',
              icon: Icons.bolt_rounded,
              size: AppButtonSize.small,
              expand: true,
              variant: urgent
                  ? AppButtonVariant.danger
                  : AppButtonVariant.primary,
              onPressed: onRecharge,
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// SUSPENDED
// ============================================================

class WalletSuspendedNote extends StatelessWidget {
  const WalletSuspendedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TAppColors.error.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TAppColors.error.withValues(alpha: .4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.block_rounded, color: TAppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your AI wallet is suspended. AI services and recharges are '
              'paused. Contact Eazotel support.',
              style: TextStyle(
                color: isDark ? TAppColors.darkText : TAppColors.lightText,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
