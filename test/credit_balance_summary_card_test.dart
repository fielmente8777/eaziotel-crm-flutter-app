import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eazotel/features/ai_wallet/screen/widgets/credit_balance_summary_card.dart';
import 'package:eazotel/features/ai_wallet/services/credit_balances_service.dart';

void main() {
  testWidgets(
    'failed card does not hide another balance; retry only reloads itself',
    (tester) async {
      var failedCalls = 0;
      var healthyCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                CreditBalanceSummaryCard(
                  title: 'WhatsApp',
                  icon: Icons.chat,
                  load: () async {
                    failedCalls++;
                    if (failedCalls == 1) throw Exception('404');
                    return const CreditBalanceSummary('50', 'WhatsApp balance');
                  },
                ),
                CreditBalanceSummaryCard(
                  title: 'SEO',
                  icon: Icons.search,
                  load: () async {
                    healthyCalls++;
                    return const CreditBalanceSummary(
                      '100 credits',
                      'SEO balance',
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('100 credits'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('50'), findsOneWidget);
      expect(healthyCalls, 1);
      expect(failedCalls, 2);
    },
  );

  testWidgets('pending request can finish after leaving the screen', (
    tester,
  ) async {
    final pending = Completer<CreditBalanceSummary>();
    await tester.pumpWidget(
      MaterialApp(
        home: CreditBalanceSummaryCard(
          title: 'Calls',
          icon: Icons.phone,
          load: () => pending.future,
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    pending.completeError(Exception('Connection failed'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
