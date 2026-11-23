import 'package:eazotel/features/ai_wallet/models/ai_wallet_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/ai_wallet/services/ai_wallet_service.dart';
import 'package:eazotel/features/ai_wallet/controller/ai_wallet_controller.dart';

void main() {
  test('wallet failure does not prevent history loading', () async {
    final controller = AiWalletController(
      fetchWallet: () async => throw Exception('Wallet unavailable'),
      fetchTransactions: (page) async => CreditTransactionPage.fromJson({
        'items': [
          {'id': 't1', 'credits': 100},
        ],
        'pagination': {'page': page, 'totalPages': 1},
      }),
    );
    await controller.refreshAll();
    expect(controller.error.value, isNotNull);
    expect(controller.transactions.single.id, 't1');
    expect(controller.txError.value, isNull);
    expect(controller.canRecharge, isFalse);
  });

  test(
    'history failure leaves wallet usable; failed refresh keeps old data',
    () async {
      var failWallet = false;
      final controller = AiWalletController(
        fetchWallet: () async {
          if (failWallet) throw Exception('Offline');
          return AiWalletData.fromJson({
            'wallet': {'availableCredits': 500},
          });
        },
        fetchTransactions: (_) async => throw Exception('History unavailable'),
      );
      await controller.refreshAll();
      expect(controller.wallet!.availableCredits, 500);
      expect(controller.txError.value, isNotNull);
      expect(controller.canRecharge, isTrue);
      failWallet = true;
      await controller.loadWallet();
      expect(controller.wallet!.availableCredits, 500);
      expect(controller.error.value, isNotNull);
      expect(controller.canRecharge, isFalse);
    },
  );

  test(
    'failed next page preserves history and retries the same page',
    () async {
      var failNextPage = true;
      final requestedPages = <int>[];
      final controller = AiWalletController(
        fetchTransactions: (page) async {
          requestedPages.add(page);
          if (page == 2 && failNextPage) throw Exception('Offline');
          return CreditTransactionPage.fromJson({
            'items': [
              {'id': 't$page', 'credits': 100},
            ],
            'pagination': {'page': page, 'totalPages': 2},
          });
        },
      );
      await controller.loadTransactions(reset: true);
      await controller.loadTransactions();
      expect(controller.transactions.length, 1);
      expect(controller.txError.value, isNotNull);
      failNextPage = false;
      await controller.retryTransactions();
      expect(requestedPages, [1, 2, 2]);
      expect(controller.transactions.length, 2);
      expect(controller.txError.value, isNull);
    },
  );

  test('missing wallet routes show availability message, not a balance', () {
    final error = ApiException(
      message: 'Requested resource was not found.',
      statusCode: 404,
      type: ApiExceptionType.notFound,
      responseBody: '{"responseMessage":"Route doesn\'t exist"}',
    );
    expect(
      AiWalletService.errorText(error, 'Failed'),
      'AI credits are currently unavailable. Please try again later.',
    );
  });

  test('other wallet errors preserve the server message', () {
    final error = ApiException(
      message: 'Forbidden',
      statusCode: 403,
      type: ApiExceptionType.forbidden,
      responseBody: '{"responseMessage":"Wallet is suspended"}',
    );
    expect(AiWalletService.errorText(error, 'Failed'), 'Wallet is suspended');
  });
  test('GET /wallet result (gian toWalletDTO + toPackageDTO)', () {
    final data = AiWalletData.fromJson({
      'wallet': {
        'balance': 800,
        'reservedCredits': 50,
        'availableCredits': 750,
        'totalUsed': 1250,
        'totalPurchased': 2000,
        'totalAdjustedIn': 0,
        'status': 'active',
        'lastRechargeAt': '2026-11-10T08:00:00.000Z',
      },
      'thresholds': {'low': 1000, 'critical': 250},
      'packages': [
        {
          'id': 'p1',
          'name': 'Starter',
          'credits': 1000,
          'price': 999,
          'currency': 'INR',
          'popular': false,
        },
        {'name': 'no id'},
      ],
    });

    expect(data.wallet.availableCredits, 750);
    expect(data.wallet.reservedCredits, 50);
    expect(data.wallet.usedShare, closeTo(0.625, 0.001));
    expect(data.wallet.lastRechargeAt, isNotNull);
    expect(data.state, CreditState.low);
    expect(data.packages.length, 1);
    expect(data.packages.first.pricePerCredit, closeTo(0.999, 0.001));
  });

  test('missing / wrong values never crash', () {
    final data = AiWalletData.fromJson({});
    expect(data.wallet.availableCredits, 0);
    expect(data.wallet.isSuspended, isFalse);
    expect(data.wallet.usedShare, 0);
    expect(data.state, CreditState.empty);
    expect(
      AiWallet.fromJson({
        'availableCredits': '500',
        'status': 'suspended',
      }).availableCredits,
      500,
    );
  });

  test('credit state like web creditState()', () {
    expect(CreditState.of(0), CreditState.empty);
    expect(CreditState.of(100), CreditState.critical);
    expect(CreditState.of(800), CreditState.low);
    expect(CreditState.of(5000), CreditState.healthy);
  });

  test('transactions page + recharge order', () {
    final page = CreditTransactionPage.fromJson({
      'items': [
        {
          'id': 't1',
          'date': '2026-11-10T08:00:00.000Z',
          'type': 'purchase',
          'description': 'Starter package recharge',
          'credits': 1000,
          'balanceAfter': 1800,
        },
        {'id': 't2', 'type': 'usage', 'credits': -12, 'balanceAfter': 1788},
      ],
      'pagination': {'page': 1, 'limit': 20, 'total': 25, 'totalPages': 2},
    });
    expect(page.items.length, 2);
    expect(page.items.first.isCredit, isTrue);
    expect(page.items.last.isCredit, isFalse);
    expect(page.hasMore, isTrue);

    final order = RechargeOrder.fromJson({
      'orderId': 'order_1',
      'amount': 99900,
      'currency': 'INR',
      'keyId': 'rzp_x',
      'credits': 1000,
      'packageName': 'Starter',
    });
    expect(order.amountPaise, 99900);
    expect(RechargeResult.fromJson({'pending': true}).pending, isTrue);
  });
}
