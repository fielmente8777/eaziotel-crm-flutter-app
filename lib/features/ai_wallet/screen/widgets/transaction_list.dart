// ============================================================
// TRANSACTION HISTORY  (web: AiWallet/components/TransactionHistory.jsx)
// Newest first: what happened, when, + / − credits, balance after.
// "Load more" brings the next page.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/ai_wallet_models.dart';
import 'wallet_balance_card.dart';

class TransactionList extends StatelessWidget {
  const TransactionList({
    super.key,
    required this.items,
    required this.hasMore,
    required this.loadingMore,
    required this.onLoadMore,
  });

  final List<CreditTransaction> items;
  final bool hasMore;
  final bool loadingMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No transactions yet',
            style: TextStyle(color: subText, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? TAppColors.darkBorder : TAppColors.lightBorder,
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 60,
                    color: isDark
                        ? TAppColors.darkBorder
                        : TAppColors.lightBorder,
                  ),
                _TransactionRow(item: items[i]),
              ],
            ],
          ),
        ),
        if (hasMore) ...[
          const SizedBox(height: 12),
          AppButton(
            label: 'Load more',
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            loading: loadingMore,
            onPressed: loadingMore ? null : onLoadMore,
          ),
        ],
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.item});

  final CreditTransaction item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final subText = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    final (icon, color, label) = switch (item.type) {
      'purchase' => (Icons.add_card_rounded, TAppColors.info, 'Purchase'),
      'usage' => (Icons.auto_awesome_rounded, subText, 'AI usage'),
      'adjustment' => (Icons.tune_rounded, TAppColors.warning, 'Adjustment'),
      _ => (Icons.receipt_long_rounded, subText, item.type),
    };

    final amount = item.isCredit
        ? '+${formatCredits(item.credits)}'
        : '−${formatCredits(item.credits.abs())}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description.isEmpty ? label : item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    label,
                    if (item.date != null)
                      DateFormat('d MMM, h:mm a').format(item.date!),
                  ].join(' · '),
                  style: TextStyle(color: subText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: TextStyle(
                  color: item.isCredit ? TAppColors.success : text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Bal ${formatCredits(item.balanceAfter)}',
                style: TextStyle(color: subText, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
