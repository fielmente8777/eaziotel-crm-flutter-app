// ============================================================
// CREDITS OVERVIEW  (Credits & Usage > Overview tab)
// web: WhatsAppCredits/WhatsAppCreditsCard.jsx (overview) + UsageBreakdown.jsx
//
// Top to bottom:
//   1. Low balance alert (balance <= wallet.lowBalanceThreshold)
//   2. Three stats : Available balance | Total loaded | Total used
//   3. Two bars    : Credits used (red > 85 %) | Free service messages
//   4. Usage this month : Marketing, Utility, (Authentication), Service + Total
//   5. Note about utility charges
//   6. Recent transactions (5) + "See all" -> Transactions tab
//
// Motion (skills/skills): bars fill once on show (300 ms kEaseOut),
// no other motion. Data: controller.billing.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_credits_controller.dart';
import '../../models/whatsapp_billing.dart';
import 'credits_format.dart';

const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);
const _blue = Color(0xFF3B82F6);
const _amber = Color(0xFFF59E0B);

class CreditsOverview extends StatelessWidget {
  const CreditsOverview({super.key, required this.controller, required this.r});

  final WhatsappCreditsController controller;
  final TResponsive r;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final billing = controller.billing.value;
      final isLoading = controller.isBillingLoading.value;
      final error = controller.billingError.value;

      if (billing == null && isLoading) return const _OverviewShimmer();
      if (billing == null) {
        return _OverviewError(
          message: error ?? "Couldn't load WhatsApp credits.",
          onRetry: controller.loadBilling,
        );
      }

      final wide = !r.isPhone;
      const gap = SizedBox(height: 14);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (billing.isLow) ...[const _LowBalance(), gap],
          _Stats(billing: billing, wide: wide),
          gap,
          _Bars(billing: billing, wide: wide),
          gap,
          _UsageTable(billing: billing, showRate: wide),
          const SizedBox(height: 10),
          const _Note(),
          if (billing.recent.isNotEmpty) ...[
            gap,
            _Recent(
              entries: billing.recent.take(5).toList(),
              onSeeAll: controller.openTransactions,
            ),
          ],
        ],
      );
    });
  }
}

// ============================================================
// 1. LOW BALANCE
// ============================================================

class _LowBalance extends StatelessWidget {
  const _LowBalance();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _red.withValues(alpha: p.isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _red.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: _red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Low balance. Paid messages stop sending when the wallet reaches zero.',
              style: TextStyle(
                color: p.isDark ? const Color(0xFFFCA5A5) : _red,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 2. STATS
// ============================================================

class _Stats extends StatelessWidget {
  const _Stats({required this.billing, required this.wide});

  final WhatsappBilling billing;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    // the balance is the hero; the other two are smaller
    final balance = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: billing.isLow
              ? const [Color(0xFFDC2626), Color(0xFFF97316)]
              : const [Color(0xFF059669), Color(0xFF16A34A)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Available balance',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(billing.balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Last recharge: ${formatDate(billing.lastRechargeAt)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );

    Widget small(String label, double value, IconData icon) => Container(
      padding: const EdgeInsets.all(14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: p.subText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(value),
              style: TextStyle(
                color: p.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    final loaded = small(
      'Total loaded',
      billing.totalLoaded,
      Icons.south_west_rounded,
    );
    final used = small(
      'Total used',
      billing.totalUsed,
      Icons.north_east_rounded,
    );

    if (wide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 4, child: balance),
            const SizedBox(width: 12),
            Expanded(flex: 3, child: loaded),
            const SizedBox(width: 12),
            Expanded(flex: 3, child: used),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        balance,
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: loaded),
            const SizedBox(width: 10),
            Expanded(child: used),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// 3. BARS
// ============================================================

class _Bars extends StatelessWidget {
  const _Bars({required this.billing, required this.wide});

  final WhatsappBilling billing;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    final usedPct = (billing.usedFraction * 100).round();
    final freeUsed = billing.freeUsed.clamp(0, billing.freeLimit);
    final freeLeft = (billing.freeLimit - freeUsed).clamp(0, billing.freeLimit);
    final freePct = (billing.freeFraction * 100).round();

    final credits = _Bar(
      title: 'Credits used',
      trailing: '$usedPct%',
      fraction: billing.usedFraction,
      color: usedPct > 85 ? _red : _blue,
      caption: 'Last recharge: ${formatDate(billing.lastRechargeAt)}',
    );

    final free = _Bar(
      title: 'Free service messages',
      trailing: '${formatCount(freeUsed)} / ${formatCount(billing.freeLimit)}',
      fraction: billing.freeFraction,
      color: freePct >= 100 ? _amber : _green,
      caption: freeLeft > 0
          ? '${formatCount(freeLeft)} free left this month'
          : 'Free limit reached: ${formatRate(billing.serviceRate)} per service message',
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: credits),
                const SizedBox(width: 24),
                Expanded(child: free),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [credits, const SizedBox(height: 18), free],
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.title,
    required this.trailing,
    required this.fraction,
    required this.color,
    required this.caption,
  });

  final String title;
  final String trailing;
  final double fraction;
  final Color color;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              trailing,
              style: TextStyle(
                color: p.subText,
                fontSize: 12.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 8,
            color: p.inner,
            alignment: Alignment.centerLeft,
            // fills once when shown (state indication, not repeated)
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              curve: kEaseOut,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(caption, style: TextStyle(color: p.subText, fontSize: 11.5)),
      ],
    );
  }
}

// ============================================================
// 4. USAGE THIS MONTH
// ============================================================

class _UsageTable extends StatelessWidget {
  const _UsageTable({required this.billing, required this.showRate});

  final WhatsappBilling billing;

  /// the Rate column hides on phones (same as web)
  final bool showRate;

  static Color _dot(String type) => switch (type) {
    'Marketing' => const Color(0xFFA855F7),
    'Utility' => _blue,
    'Authentication' => _amber,
    _ => _green,
  };

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    TextStyle head = TextStyle(
      color: p.subText,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );
    TextStyle num = TextStyle(
      color: p.text,
      fontSize: 13,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    Widget row({
      required Widget first,
      required Widget messages,
      required Widget rate,
      required Widget cost,
      Color? background,
    }) => Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(child: first),
          SizedBox(
            width: 72,
            child: Align(alignment: Alignment.centerRight, child: messages),
          ),
          if (showRate)
            SizedBox(
              width: 84,
              child: Align(alignment: Alignment.centerRight, child: rate),
            ),
          SizedBox(
            width: 90,
            child: Align(alignment: Alignment.centerRight, child: cost),
          ),
        ],
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Usage this month',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (billing.cycleLabel.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.inner,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      billing.cycleLabel,
                      style: TextStyle(color: p.subText, fontSize: 11.5),
                    ),
                  ),
              ],
            ),
          ),
          row(
            background: p.inner,
            first: Text('TYPE', style: head),
            messages: Text('MESSAGES', style: head),
            rate: Text('RATE', style: head),
            cost: Text('COST', style: head),
          ),
          for (final u in billing.usage) ...[
            Divider(height: 1, color: p.border),
            row(
              first: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _dot(u.type),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.type,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          u.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.subText, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              messages: Text(formatCount(u.messages), style: num),
              rate: Text(
                formatRate(u.rate),
                style: num.copyWith(color: p.subText),
              ),
              cost: Text(
                formatMoney(u.cost),
                style: num.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
          Divider(height: 1, color: p.border),
          row(
            background: p.inner,
            first: Text(
              'Total',
              style: TextStyle(
                color: p.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            messages: Text(
              formatCount(billing.totalMessages),
              style: num.copyWith(fontWeight: FontWeight.w700),
            ),
            rate: const SizedBox.shrink(),
            cost: Text(
              formatMoney(billing.totalCost),
              style: num.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 5. NOTE
// ============================================================

class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline_rounded, size: 14, color: p.subText),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'From 1 Oct 2026, utility messages inside the 24-hour window are '
            'charged and are not covered by the 1,000 free service messages. '
            'Rates shown are for Indian numbers.',
            style: TextStyle(color: p.subText, fontSize: 11.5, height: 1.4),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 6. RECENT TRANSACTIONS
// ============================================================

class _Recent extends StatelessWidget {
  const _Recent({required this.entries, required this.onSeeAll});

  final List<WalletEntry> entries;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      decoration: p.softCard,
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent transactions',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppButton(
                label: 'See all',
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: onSeeAll,
              ),
            ],
          ),
          for (final (i, t) in entries.indexed) ...[
            if (i > 0) Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 6, 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: (t.isCredit ? _green : _red).withValues(
                        alpha: p.isDark ? 0.2 : 0.1,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      t.isCredit
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      size: 17,
                      color: t.isCredit ? _green : _red,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.note.isEmpty ? t.type : t.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.text, fontSize: 13.5),
                        ),
                        Text(
                          formatDate(t.createdAt),
                          style: TextStyle(color: p.subText, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${t.isCredit ? '+' : '−'}${formatMoney(t.amount)}',
                    style: TextStyle(
                      color: t.isCredit ? _green : _red,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// LOADING + ERROR
// ============================================================

class _OverviewShimmer extends StatelessWidget {
  const _OverviewShimmer();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget box(double h) => Container(
      height: h,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
      ),
    );

    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: p.inner,
      child: Column(children: [box(110), box(80), box(90), box(220)]),
    );
  }
}

class _OverviewError extends StatelessWidget {
  const _OverviewError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, color: _red, size: 34),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.subText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
