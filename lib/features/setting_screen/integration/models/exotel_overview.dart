// ============================================================
// EXOTEL OVERVIEW (Settings > Integration > Exotel > Manage)
//
// Real JSON, GET /api/v1/call/account/overview -> result.doc (checked 2026-11-04):
// {"connected":true,"connectedAt":"..","updatedAt":"..",
//  "config":{"accountSID","subDomain","virtualNumber","apiKey"(masked)},
//  "balance":{"amount":3381.43,"currency":"INR","pricingPlan":null,
//             "updatedAt":null,"isLow":false,"isEmpty":false,"lowThreshold":500,
//             "level":"ok","daysLeft":3555.4,"runsOutAt":"..","dailySpend":0.95},
//  "balanceError":null,"checkedAt":".."}
// balance is null when Exotel did not answer; balanceError = {status, message}.
// ============================================================

import 'package:intl/intl.dart';

String exotelMoney(double amount, [String currency = 'INR']) {
  try {
    return NumberFormat.simpleCurrency(
      locale: 'en_IN',
      name: currency,
    ).format(amount);
  } catch (_) {
    return '$currency ${amount.toStringAsFixed(2)}';
  }
}

enum ExotelLevel { ok, warn, error }

class ExotelBalance {
  const ExotelBalance({
    required this.amount,
    required this.currency,
    required this.lowThreshold,
    required this.isLow,
    required this.isEmpty,
    this.pricingPlan,
    this.updatedAt,
    this.level,
    this.daysLeft,
    this.dailySpend,
  });

  final double amount;
  final String currency;
  final double lowThreshold;
  final bool isLow;
  final bool isEmpty;
  final String? pricingPlan;
  final DateTime? updatedAt;

  /// Server's forecast: ok / low / empty (older servers don't send it)
  final String? level;
  final double? daysLeft;
  final double? dailySpend;

  /// The server's forecast decides when it has one
  ExotelLevel get tone => switch (level) {
    'empty' => ExotelLevel.error,
    'low' => ExotelLevel.warn,
    'ok' => ExotelLevel.ok,
    _ =>
      isEmpty
          ? ExotelLevel.error
          : isLow
          ? ExotelLevel.warn
          : ExotelLevel.ok,
  };

  String get toneLabel => switch (tone) {
    ExotelLevel.ok => 'Healthy',
    ExotelLevel.warn => 'Running low',
    ExotelLevel.error => 'Empty',
  };

  /// The bar is full at four times the warning level (min 2 % so it shows)
  double get filled {
    final full = lowThreshold * 4;
    if (full <= 0) return 1;
    return (amount / full).clamp(0.02, 1.0);
  }

  /// Text under the bar, same as web
  String get note {
    final days = daysLeft;
    final String start;
    if (days != null) {
      final whole = days.floor();
      final left = days < 1
          ? 'Less than a day'
          : 'About $whole day${whole == 1 ? '' : 's'}';
      final spend = dailySpend;
      final perDay = spend != null && spend > 0
          ? ' (about ${exotelMoney(spend, currency)} a day)'
          : '';
      start =
          '$left of calls left at your current usage$perDay. '
          'We warn admins 2 days before it runs out.';
    } else {
      start =
          'We warn you below ${exotelMoney(lowThreshold, currency)} until we '
          'have a day of usage to forecast from.';
    }
    return '$start When it reaches zero, calls from the dashboard fail.';
  }

  factory ExotelBalance.fromJson(Map<String, dynamic> json) {
    return ExotelBalance(
      amount: _num(json['amount']) ?? 0,
      currency: _str(json['currency']) ?? 'INR',
      lowThreshold: _num(json['lowThreshold']) ?? 0,
      isLow: json['isLow'] == true,
      isEmpty: json['isEmpty'] == true,
      pricingPlan: _str(json['pricingPlan']),
      // Exotel sends "2026-11-04 10:30:00"
      updatedAt: _date(_str(json['updatedAt'])?.replaceFirst(' ', 'T')),
      level: _str(json['level']),
      daysLeft: _num(json['daysLeft']),
      dailySpend: _num(json['dailySpend']),
    );
  }
}

/// One row of "Connection health" (web integrationHealth.js exotelChecks)
class ExotelCheck {
  const ExotelCheck({
    required this.id,
    required this.label,
    required this.level,
    required this.detail,
  });

  /// keys / balance / number: picks the button on a problem row
  final String id;
  final String label;
  final ExotelLevel level;
  final String detail;
}

class ExotelOverview {
  const ExotelOverview({
    required this.connected,
    this.connectedAt,
    this.updatedAt,
    this.checkedAt,
    this.accountSid,
    this.subDomain,
    this.virtualNumber,
    this.apiKey,
    this.balance,
    this.balanceErrorStatus,
    this.balanceErrorMessage,
  });

  final bool connected;
  final DateTime? connectedAt;

  /// Keys last changed
  final DateTime? updatedAt;
  final DateTime? checkedAt;
  final String? accountSid;
  final String? subDomain;
  final String? virtualNumber;

  /// Masked by the server
  final String? apiKey;
  final ExotelBalance? balance;
  final int? balanceErrorStatus;
  final String? balanceErrorMessage;

  bool get hasBalanceError =>
      balanceErrorStatus != null || balanceErrorMessage != null;

  List<ExotelCheck> get checks {
    if (!connected) return const [];
    final out = <ExotelCheck>[];

    if (balanceErrorStatus == 401) {
      out.add(
        const ExotelCheck(
          id: 'keys',
          label: 'API keys',
          level: ExotelLevel.error,
          detail:
              'Exotel rejects the saved API key or token. Update the keys below.',
        ),
      );
    } else if (hasBalanceError) {
      out.add(
        ExotelCheck(
          id: 'keys',
          label: 'Exotel account',
          level: ExotelLevel.warn,
          detail: balanceErrorMessage ?? 'Exotel did not answer.',
        ),
      );
    } else {
      out.add(
        const ExotelCheck(
          id: 'keys',
          label: 'API keys',
          level: ExotelLevel.ok,
          detail: 'Exotel accepts the saved keys.',
        ),
      );
    }

    final b = balance;
    if (b != null) {
      final money = exotelMoney(b.amount, b.currency);
      if (b.isEmpty) {
        out.add(
          ExotelCheck(
            id: 'balance',
            label: 'Calling balance',
            level: ExotelLevel.error,
            detail:
                'Balance is $money. Calls fail until you recharge your Exotel account.',
          ),
        );
      } else if (b.isLow) {
        out.add(
          ExotelCheck(
            id: 'balance',
            label: 'Calling balance',
            level: ExotelLevel.warn,
            detail:
                'Only $money left (below '
                '${exotelMoney(b.lowThreshold, b.currency)}). '
                "Recharge soon so calls don't stop.",
          ),
        );
      } else {
        out.add(
          ExotelCheck(
            id: 'balance',
            label: 'Calling balance',
            level: ExotelLevel.ok,
            detail: '$money available.',
          ),
        );
      }
    }

    final number = virtualNumber;
    out.add(
      number != null
          ? ExotelCheck(
              id: 'number',
              label: 'Exotel number',
              level: ExotelLevel.ok,
              detail: 'Guests see calls from $number.',
            )
          : const ExotelCheck(
              id: 'number',
              label: 'Exotel number',
              level: ExotelLevel.error,
              detail:
                  'No Exotel virtual number is saved, so calls have no caller ID.',
            ),
    );
    return out;
  }

  factory ExotelOverview.fromJson(Map<String, dynamic> json) {
    final config = json['config'] is Map ? json['config'] as Map : const {};
    final balance = json['balance'];
    final error = json['balanceError'];

    return ExotelOverview(
      connected: json['connected'] == true,
      connectedAt: _date(_str(json['connectedAt'])),
      updatedAt: _date(_str(json['updatedAt'])),
      checkedAt: _date(_str(json['checkedAt'])),
      accountSid: _str(config['accountSID']),
      subDomain: _str(config['subDomain']),
      virtualNumber: _str(config['virtualNumber']),
      apiKey: _str(config['apiKey']),
      balance: balance is Map
          ? ExotelBalance.fromJson(Map<String, dynamic>.from(balance))
          : null,
      balanceErrorStatus: error is Map
          ? int.tryParse('${error['status'] ?? ''}')
          : null,
      balanceErrorMessage: error is Map ? _str(error['message']) : null,
    );
  }
}

String? _str(dynamic v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty || s == 'null' ? null : s;
}

double? _num(dynamic v) => double.tryParse('${v ?? ''}');

DateTime? _date(String? v) =>
    v == null ? null : DateTime.tryParse(v)?.toLocal();
