// ============================================================
// CALLING BALANCE POP-UP (web: components/BalanceAlert/BalanceAlertDialog.jsx)
//
//   admin  : message, balance, runs out around ..,
//            [Remind me tomorrow] [Recharge on Exotel]
//   caller : message only, [OK, got it]
// Amber when low, red when used up.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/balance_alert_model.dart';

Future<void> showBalanceAlertDialog(BuildContext context, BalanceAlert alert) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => _BalanceAlertDialog(alert: alert),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: kEaseOut);
      return FadeTransition(
        opacity: curved,
        child: reduceMotion(context)
            ? child
            : ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1).animate(curved),
                child: child,
              ),
      );
    },
  );
}

String _money(double amount, String currency) {
  try {
    return NumberFormat.simpleCurrency(
      locale: 'en_IN',
      name: currency,
    ).format(amount);
  } catch (_) {
    return '$currency ${amount.toStringAsFixed(2)}';
  }
}

class _BalanceAlertDialog extends StatelessWidget {
  const _BalanceAlertDialog({required this.alert});

  final BalanceAlert alert;

  Future<void> _recharge(BuildContext context) async {
    final uri = Uri.tryParse(alert.rechargeUrl ?? '');
    Navigator.of(context).pop();
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final inner = isDark
        ? TAppColors.darkBorder.withValues(alpha: .35)
        : TAppColors.lightBorder.withValues(alpha: .35);
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final tone = alert.isEmpty ? TAppColors.error : TAppColors.warning;

    final amount = alert.amount;
    final runsOut = alert.runsOutAt;
    final showAmount = alert.isAdmin && amount != null;
    final canRecharge = alert.isAdmin && alert.rechargeUrl != null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Material(
            color: card,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        alert.isEmpty
                            ? Icons.phone_disabled_rounded
                            : Icons.account_balance_wallet_rounded,
                        color: tone,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    alert.title,
                    style: TextStyle(
                      color: text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    alert.message,
                    style: TextStyle(color: sub, fontSize: 14, height: 1.45),
                  ),
                  if (showAmount) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: inner,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Exotel calling balance',
                            style: TextStyle(color: sub, fontSize: 12),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _money(amount, alert.currency),
                            style: TextStyle(
                              color: tone,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!alert.isEmpty && runsOut != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Expected to run out around '
                              '${DateFormat('EEE, d MMM, h:mm a').format(runsOut)}',
                              style: TextStyle(color: sub, fontSize: 12),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (canRecharge) ...[
                    AppButton(
                      label: 'Recharge on Exotel',
                      icon: Icons.open_in_new_rounded,
                      expand: true,
                      variant: alert.isEmpty
                          ? AppButtonVariant.danger
                          : AppButtonVariant.primary,
                      onPressed: () => _recharge(context),
                    ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: 'Remind me tomorrow',
                      expand: true,
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ] else
                    AppButton(
                      label: 'OK, got it',
                      expand: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
