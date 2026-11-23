// ============================================================
// CALLING BALANCE ALERT
//
// GET /api/v1/call/balance-alert -> result.doc
// Real JSON when fine: {"level":"ok","audience":"admin"}
// Low / used up (gian exotelBalanceAlert.service.ts, not seen live yet):
// {"level":"low"|"empty","audience":"admin"|"caller","title","message",
//  "alertKey":"low:2026-11-04", admin only: "amount","currency","daysLeft",
//  "runsOutAt","rechargeUrl"}
// ============================================================

class BalanceAlert {
  const BalanceAlert({
    required this.level,
    this.audience,
    this.title = '',
    this.message = '',
    this.alertKey = '',
    this.amount,
    this.currency = 'INR',
    this.runsOutAt,
    this.rechargeUrl,
  });

  /// none / ok / low / empty
  final String level;

  /// admin (amount + recharge) / caller (only a warning) / null
  final String? audience;
  final String title;
  final String message;

  /// Level + date: closing the pop-up hides it for this key only, so it comes
  /// back tomorrow, or the same day when low becomes empty
  final String alertKey;
  final double? amount;
  final String currency;
  final DateTime? runsOutAt;
  final String? rechargeUrl;

  bool get isEmpty => level == 'empty';
  bool get isAdmin => audience == 'admin';
  bool get shouldShow =>
      (level == 'low' || level == 'empty') && alertKey.isNotEmpty;

  factory BalanceAlert.fromJson(Map<String, dynamic> json) {
    String str(String key) => json[key]?.toString().trim() ?? '';

    final url = str('rechargeUrl');
    return BalanceAlert(
      level: str('level').isEmpty ? 'none' : str('level'),
      audience: str('audience').isEmpty ? null : str('audience'),
      title: str('title'),
      message: str('message'),
      alertKey: str('alertKey'),
      amount: double.tryParse(str('amount')),
      currency: str('currency').isEmpty ? 'INR' : str('currency'),
      runsOutAt: DateTime.tryParse(str('runsOutAt'))?.toLocal(),
      rechargeUrl: url.isEmpty ? null : url,
    );
  }
}
