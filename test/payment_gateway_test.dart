import 'package:eazotel/features/dashboard_screen/models/auth_user_model.dart';
import 'package:eazotel/features/payment_gateway/models/razorpay_payment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const item = {
    'id': 'pay_1',
    'order_id': 'order_1',
    'amount': 150050,
    'currency': 'INR',
    'status': 'captured',
    'method': 'upi',
    'vpa': 'a@upi',
    'email': 'a@b.co',
    'contact': '+919876543210',
    'created_at': 1700000000,
  };

  group('page', () {
    test('real answers without payments are empty', () {
      expect(parsePaymentPage({'Details': {}, 'status': false}), isEmpty);
      expect(
        parsePaymentPage({
          'Details': {'items': []},
          'status': true,
        }),
        isEmpty,
      );
      expect(parsePaymentPage(null), isEmpty);
    });

    test('reversed like web', () {
      final list = parsePaymentPage({
        'status': true,
        'Details': {
          'items': [
            {'id': 'first'},
            {'id': 'second'},
          ],
        },
      });
      expect(list.map((e) => e.id), ['second', 'first']);
    });
  });

  test('found payment', () {
    expect(parseFoundPayment({'status': false, 'Details': {}}), isEmpty);
    expect(parseFoundPayment({'status': true, 'Details': {}}), isEmpty);
    expect(
      parseFoundPayment({'status': true, 'Details': item}).single.id,
      'pay_1',
    );
  });

  test('payment labels', () {
    final payment = RazorpayPayment.fromJson(item);
    expect(payment.amountLabel, contains('1,500.50'));
    expect(payment.statusLabel, 'Paid');
    expect(payment.tone, PaymentTone.success);
    expect(payment.createdAt?.toUtc().year, 2023);

    const empty = RazorpayPayment();
    expect(empty.amountLabel, '—');
    expect(empty.dateLabel, '—');
    expect(empty.statusLabel, '—');
    expect(RazorpayPayment.fromJson({'status': 'odd'}).statusLabel, 'odd');
  });

  group('menu access (web useSidebarItems)', () {
    AuthUserModel user(bool admin, List<Map<String, dynamic>> locations) =>
        AuthUserModel.fromJson({
          'isAdmin': admin,
          'assigned_location': locations,
        });

    test('admin always', () {
      expect(user(true, const []).canUsePaymentGateway('1'), isTrue);
    });

    test('team member follows the location scope', () {
      final member = user(false, [
        {
          'hid': '1',
          'accessScope': {'gatewayManager': true},
        },
        {
          'hid': '2',
          'accessScope': {'gatewayManager': false},
        },
        {'hid': '3'},
      ]);
      expect(member.canUsePaymentGateway('1'), isTrue);
      expect(member.canUsePaymentGateway('2'), isFalse);
      expect(member.canUsePaymentGateway('3'), isTrue);
    });
  });
}
