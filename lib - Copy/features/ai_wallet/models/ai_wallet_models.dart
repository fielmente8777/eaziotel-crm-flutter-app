// ============================================================
// AI WALLET MODELS  (web: pages/AiWallet, gian services/aiCredits)
//   AiWalletData      : everything GET /wallet returns
//   AiWallet          : the balance + totals
//   CreditPackage     : a recharge pack (1000 credits for ₹999 ...)
//   CreditTransaction : one row of the history
//   CreditState       : healthy / low / critical / empty
// ============================================================

// ---------- tolerant readers: a missing / wrong value never crashes ----------

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

double _double(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

String _str(dynamic v) => v == null ? '' : '$v';

DateTime? _date(dynamic v) =>
    v == null ? null : DateTime.tryParse('$v')?.toLocal();

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

List<Map<String, dynamic>> _list(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

// ============================================================
// WALLET
// ============================================================

class AiWallet {
  const AiWallet({
    required this.availableCredits,
    required this.reservedCredits,
    required this.totalPurchased,
    required this.totalAdjustedIn,
    required this.totalUsed,
    required this.status,
    this.lastRechargeAt,
  });

  /// What can be spent now (balance minus credits held for running requests)
  final int availableCredits;

  /// Held for AI requests still running
  final int reservedCredits;
  final int totalPurchased;

  /// Credits Eazotel support added by hand
  final int totalAdjustedIn;
  final int totalUsed;

  /// 'active' | 'suspended'
  final String status;
  final DateTime? lastRechargeAt;

  bool get isSuspended => status == 'suspended';

  /// 0..1 share of all credits received that is used
  double get usedShare {
    final received = totalPurchased + totalAdjustedIn;
    return received == 0 ? 0 : (totalUsed / received).clamp(0, 1).toDouble();
  }

  factory AiWallet.fromJson(Map<String, dynamic> json) => AiWallet(
    availableCredits: _int(json['availableCredits']),
    reservedCredits: _int(json['reservedCredits']),
    totalPurchased: _int(json['totalPurchased']),
    totalAdjustedIn: _int(json['totalAdjustedIn']),
    totalUsed: _int(json['totalUsed']),
    status: _str(json['status']).isEmpty ? 'active' : _str(json['status']),
    lastRechargeAt: _date(json['lastRechargeAt']),
  );
}

// ============================================================
// CREDIT STATE (web aiCredits.js creditState)
// ============================================================

enum CreditState {
  healthy,
  low,
  critical,
  empty;

  /// [low] / [critical] come from the server (admin settings)
  static CreditState of(int balance, {int low = 1000, int critical = 250}) {
    if (balance <= 0) return CreditState.empty;
    if (balance < critical) return CreditState.critical;
    if (balance < low) return CreditState.low;
    return CreditState.healthy;
  }
}

// ============================================================
// PACKAGE
// ============================================================

class CreditPackage {
  const CreditPackage({
    required this.id,
    required this.name,
    required this.credits,
    required this.price,
    required this.currency,
    required this.popular,
  });

  final String id;
  final String name;
  final int credits;

  /// In rupees (the order API turns it into paise for Razorpay)
  final double price;
  final String currency;
  final bool popular;

  /// ₹ per credit, to compare packs
  double get pricePerCredit => credits == 0 ? 0 : price / credits;

  factory CreditPackage.fromJson(Map<String, dynamic> json) => CreditPackage(
    id: _str(json['id'] ?? json['_id']),
    name: _str(json['name']),
    credits: _int(json['credits']),
    price: _double(json['price']),
    currency: _str(json['currency']).isEmpty ? 'INR' : _str(json['currency']),
    popular: json['popular'] == true,
  );
}

// ============================================================
// GET /wallet
// ============================================================

class AiWalletData {
  const AiWalletData({
    required this.wallet,
    required this.lowThreshold,
    required this.criticalThreshold,
    required this.packages,
    this.isPreview = false,
  });

  final AiWallet wallet;
  final int lowThreshold;
  final int criticalThreshold;
  final List<CreditPackage> packages;

  /// Web's inProgress fallback is sample data, never a spendable balance.
  final bool isPreview;

  CreditState get state => CreditState.of(
    wallet.availableCredits,
    low: lowThreshold,
    critical: criticalThreshold,
  );

  /// [json] = the `result` object of the response
  factory AiWalletData.fromJson(Map<String, dynamic> json) {
    final thresholds = _map(json['thresholds']);
    return AiWalletData(
      isPreview: json['inProgress'] == true,
      wallet: AiWallet.fromJson(_map(json['wallet'])),
      lowThreshold: thresholds['low'] == null ? 1000 : _int(thresholds['low']),
      criticalThreshold: thresholds['critical'] == null
          ? 250
          : _int(thresholds['critical']),
      packages: _list(
        json['packages'],
      ).map(CreditPackage.fromJson).where((p) => p.id.isNotEmpty).toList(),
    );
  }
}

// ============================================================
// TRANSACTION (history row)
// ============================================================

class CreditTransaction {
  const CreditTransaction({
    required this.id,
    required this.type,
    required this.description,
    required this.credits,
    required this.balanceAfter,
    this.date,
  });

  final String id;

  /// 'purchase' | 'usage' | 'adjustment'
  final String type;
  final String description;

  /// + added, − spent
  final int credits;
  final int balanceAfter;
  final DateTime? date;

  bool get isCredit => credits > 0;

  factory CreditTransaction.fromJson(Map<String, dynamic> json) =>
      CreditTransaction(
        id: _str(json['id'] ?? json['_id']),
        type: _str(json['type']),
        description: _str(json['description']),
        credits: _int(json['credits']),
        balanceAfter: _int(json['balanceAfter']),
        date: _date(json['date']),
      );
}

/// One page of the history
class CreditTransactionPage {
  const CreditTransactionPage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  final List<CreditTransaction> items;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory CreditTransactionPage.fromJson(Map<String, dynamic> json) {
    final pagination = _map(json['pagination']);
    return CreditTransactionPage(
      items: _list(json['items']).map(CreditTransaction.fromJson).toList(),
      page: _int(pagination['page']),
      totalPages: _int(pagination['totalPages']),
    );
  }
}

// ============================================================
// RECHARGE
// ============================================================

/// POST /recharge -> what Razorpay checkout needs
class RechargeOrder {
  const RechargeOrder({
    required this.orderId,
    required this.amountPaise,
    required this.currency,
    required this.keyId,
    required this.credits,
    required this.packageName,
  });

  final String orderId;
  final int amountPaise;
  final String currency;
  final String keyId;
  final int credits;
  final String packageName;

  factory RechargeOrder.fromJson(Map<String, dynamic> json) => RechargeOrder(
    orderId: _str(json['orderId']),
    amountPaise: _int(json['amount']),
    currency: _str(json['currency']).isEmpty ? 'INR' : _str(json['currency']),
    keyId: _str(json['keyId']),
    credits: _int(json['credits']),
    packageName: _str(json['packageName']),
  );
}

/// POST /recharge/verify
class RechargeResult {
  const RechargeResult({required this.pending, required this.credits});

  /// Paid, but Razorpay has not confirmed yet (credits come a bit later)
  final bool pending;
  final int credits;

  factory RechargeResult.fromJson(Map<String, dynamic> json) => RechargeResult(
    pending: json['pending'] == true,
    credits: _int(json['credits']),
  );
}
