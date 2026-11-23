// ============================================================
// RAZORPAY PAYMENT (web: pages/Gateways/components/PaymentsTable.jsx)
//
// Real JSON (2026-11-04): hid 41913874 -> {"Details":{},"status":false},
// hid 11974255 -> status true, items []. No hotel with payments was found,
// so these fields come from the web table, not from a real payment.
// Amount is in paise, created_at in seconds.
// ============================================================

import 'package:intl/intl.dart';

const paymentPageSize = 10;

enum PaymentTone { success, info, warning, error, neutral }

class RazorpayPayment {
  const RazorpayPayment({
    this.id = '',
    this.orderId = '',
    this.email = '',
    this.contact = '',
    this.method = '',
    this.vpa = '',
    this.status = '',
    this.currency = 'INR',
    this.amount,
    this.createdAt,
  });

  final String id;
  final String orderId;
  final String email;
  final String contact;
  final String method;
  final String vpa;
  final String status;
  final String currency;

  /// In paise
  final num? amount;
  final DateTime? createdAt;

  factory RazorpayPayment.fromJson(Map<String, dynamic> json) {
    String str(String key) {
      final text = json[key]?.toString().trim() ?? '';
      return text == 'null' ? '' : text;
    }

    final seconds = num.tryParse(str('created_at'));

    return RazorpayPayment(
      id: str('id'),
      orderId: str('order_id'),
      email: str('email'),
      contact: str('contact'),
      method: str('method'),
      vpa: str('vpa'),
      status: str('status').toLowerCase(),
      currency: str('currency').isEmpty ? 'INR' : str('currency'),
      amount: num.tryParse(str('amount')),
      createdAt: seconds == null || seconds == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000),
    );
  }

  String get amountLabel {
    final value = amount;
    if (value == null) return '—';
    return NumberFormat.simpleCurrency(
      locale: 'en_IN',
      name: currency.toUpperCase(),
    ).format(value / 100);
  }

  String get dateLabel {
    final date = createdAt;
    return date == null ? '—' : DateFormat('d MMM yyyy, h:mm a').format(date);
  }

  String get statusLabel => switch (status) {
    'captured' => 'Paid',
    'authorized' => 'Authorized',
    'created' || 'pending' => 'Pending',
    'refunded' => 'Refunded',
    'failed' => 'Failed',
    '' => '—',
    _ => status,
  };

  PaymentTone get tone => switch (status) {
    'captured' => PaymentTone.success,
    'authorized' || 'refunded' => PaymentTone.info,
    'created' || 'pending' => PaymentTone.warning,
    'failed' => PaymentTone.error,
    _ => PaymentTone.neutral,
  };
}

/// One page of the list. Web shows it in the reverse of the API's order.
List<RazorpayPayment> parsePaymentPage(dynamic json) {
  if (json is! Map || json['status'] != true) return const [];
  final details = json['Details'];
  final items = details is Map ? details['items'] : null;
  if (items is! List) return const [];

  return items
      .whereType<Map>()
      .map((e) => RazorpayPayment.fromJson(Map<String, dynamic>.from(e)))
      .toList()
      .reversed
      .toList();
}

/// Answer of a search by order / payment id: one payment, or nothing
List<RazorpayPayment> parseFoundPayment(dynamic json) {
  if (json is! Map || json['status'] != true) return const [];
  final details = json['Details'];
  if (details is! Map || details.isEmpty) return const [];
  return [RazorpayPayment.fromJson(Map<String, dynamic>.from(details))];
}
