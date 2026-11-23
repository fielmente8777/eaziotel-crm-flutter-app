import 'package:eazotel/features/Calls%20Management/models/balance_alert_model.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/balance_alert_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> open(WidgetTester tester, BalanceAlert alert) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showBalanceAlertDialog(context, alert),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('BalanceAlert.fromJson', () {
    test('real ok response shows nothing', () {
      final alert = BalanceAlert.fromJson({'level': 'ok', 'audience': 'admin'});
      expect(alert.shouldShow, isFalse);
      expect(alert.isAdmin, isTrue);
    });

    test('low with alertKey shows, numbers as string are read', () {
      final alert = BalanceAlert.fromJson({
        'level': 'low',
        'audience': 'admin',
        'alertKey': 'low:2026-11-04',
        'amount': '120.5',
        'runsOutAt': '2026-11-06T10:00:00.000Z',
        'rechargeUrl': 'https://my.exotel.com/abc',
      });
      expect(alert.shouldShow, isTrue);
      expect(alert.amount, 120.5);
      expect(alert.currency, 'INR');
      expect(alert.runsOutAt, isNotNull);
    });

    test('missing level is none', () {
      expect(BalanceAlert.fromJson({}).level, 'none');
    });
  });

  testWidgets('admin, low: amount, run-out time, recharge + remind', (t) async {
    await open(
      t,
      BalanceAlert(
        level: 'low',
        audience: 'admin',
        title: 'Calling balance is running low',
        message: 'Recharge your Exotel account to keep calling.',
        alertKey: 'low:2026-11-04',
        amount: 120.5,
        runsOutAt: DateTime(2026, 11, 6, 10),
        rechargeUrl: 'https://my.exotel.com/abc',
      ),
    );

    expect(find.text('Calling balance is running low'), findsOneWidget);
    expect(find.textContaining('120.50'), findsOneWidget);
    expect(find.textContaining('Expected to run out around'), findsOneWidget);
    expect(find.text('Recharge on Exotel'), findsOneWidget);
    expect(find.text('Remind me tomorrow'), findsOneWidget);

    await t.tap(find.text('Remind me tomorrow'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Calling balance is running low'), findsNothing);
  });

  testWidgets('admin, empty: no run-out time', (t) async {
    await open(
      t,
      const BalanceAlert(
        level: 'empty',
        audience: 'admin',
        title: 'Calling balance used up',
        message: 'Calls will fail until you recharge.',
        alertKey: 'empty:2026-11-04',
        amount: 0,
        rechargeUrl: 'https://my.exotel.com/abc',
      ),
    );

    expect(find.text('Exotel calling balance'), findsOneWidget);
    expect(find.textContaining('Expected to run out'), findsNothing);
    expect(find.text('Recharge on Exotel'), findsOneWidget);
  });

  testWidgets('caller: only the warning, no amount or recharge', (t) async {
    await open(
      t,
      const BalanceAlert(
        level: 'low',
        audience: 'caller',
        title: 'Calling may stop soon',
        message: 'Please tell your account admin.',
        alertKey: 'low:2026-11-04',
      ),
    );

    expect(find.text('Calling may stop soon'), findsOneWidget);
    expect(find.text('Exotel calling balance'), findsNothing);
    expect(find.text('Recharge on Exotel'), findsNothing);
    expect(find.text('OK, got it'), findsOneWidget);
  });
}
