// ============================================================
// RECHARGE PACKAGES  (web: AiWallet/components/RechargePackages.jsx)
// One tile per pack: price, credits, ₹ per 100 credits, Recharge.
// 2 per row on phones, 4 on wide screens.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/ai_wallet_models.dart';
import 'wallet_balance_card.dart';

String formatMoney(double amount, String currency) =>
    NumberFormat.simpleCurrency(
      locale: 'en_IN',
      name: currency,
      decimalDigits: 0,
    ).format(amount);

class RechargePackages extends StatelessWidget {
  const RechargePackages({
    super.key,
    required this.packages,
    required this.onRecharge,
    this.payingPackageId,
    this.enabled = true,
  });

  final List<CreditPackage> packages;
  final bool enabled;
  final ValueChanged<CreditPackage> onRecharge;

  /// The pack being paid for: its button spins, the others wait
  final String? payingPackageId;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    if (packages.isEmpty) {
      return Text(
        'No recharge packages are available right now. '
        'Contact Eazotel support.',
        style: TextStyle(color: subText, fontSize: 13),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 600 ? 4 : 2;
        const gap = 12.0;
        final width = (box.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final pack in packages)
              SizedBox(
                width: width,
                child: _PackageTile(
                  pack: pack,
                  paying: payingPackageId == pack.id,
                  locked: !enabled || payingPackageId != null,
                  onTap: () => onRecharge(pack),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.pack,
    required this.paying,
    required this.locked,
    required this.onTap,
  });

  final CreditPackage pack;
  final bool paying;

  /// Some pack is being paid for
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: pack.popular ? primary : border,
          width: pack.popular ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pack.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (pack.popular) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Most popular',
                style: TextStyle(
                  color: primary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            formatMoney(pack.price, pack.currency),
            style: TextStyle(
              color: text,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.check_rounded,
                size: 15,
                color: TAppColors.success,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${formatCredits(pack.credits)} credits',
                  style: TextStyle(color: subText, fontSize: 12.5),
                ),
              ),
            ],
          ),
          Text(
            '${formatMoney(pack.pricePerCredit * 100, pack.currency)} '
            'per 100 credits',
            style: TextStyle(color: subText, fontSize: 11),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Recharge',
            icon: Icons.bolt_rounded,
            size: AppButtonSize.small,
            expand: true,
            variant: pack.popular
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
            loading: paying,
            onPressed: locked ? null : onTap,
          ),
        ],
      ),
    );
  }
}
