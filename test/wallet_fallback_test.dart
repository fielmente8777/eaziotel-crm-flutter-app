import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/ai_wallet/services/ai_wallet_service.dart';
import 'package:eazotel/features/ai_wallet/services/credit_balances_service.dart';
import 'package:eazotel/features/ai_wallet/controller/ai_wallet_controller.dart';

ApiException failure(int status, String message) => ApiException(
  message: message,
  statusCode: status,
  type: ApiExceptionType.unknown,
  responseBody: jsonEncode({'responseMessage': message}),
);

void main() {
  test(
    '404 shows labelled web demo packages and cannot start checkout',
    () async {
      final data = await AiWalletService.getWallet(
        fetchBody: () async => throw failure(404, "Route doesn't exist"),
      );
      expect(data.isPreview, isTrue);
      expect(data.wallet.availableCredits, 532);
      expect(data.packages.map((p) => p.credits), [1000, 5000, 15000, 50000]);
      final controller = AiWalletController(fetchWallet: () async => data);
      await controller.loadWallet();
      expect(controller.canRecharge, isFalse);
      await controller.recharge(data.packages.first);
      expect(controller.payingPackageId.value, isNull);
    },
  );

  test('live wallet replaces preview on retry and enables recharge', () async {
    var live = false;
    final controller = AiWalletController(
      fetchWallet: () => AiWalletService.getWallet(
        fetchBody: () async {
          if (!live) throw failure(404, "Route doesn't exist");
          return jsonEncode({
            'success': true,
            'result': {
              'wallet': {'availableCredits': 800},
            },
          });
        },
      ),
    );
    await controller.loadWallet();
    expect(controller.data.value!.isPreview, isTrue);
    live = true;
    await controller.loadWallet();
    expect(controller.data.value!.isPreview, isFalse);
    expect(controller.wallet!.availableCredits, 800);
    expect(controller.canRecharge, isTrue);
  });

  test('auth and server errors never become demo data', () async {
    for (final status in [401, 403, 500]) {
      await expectLater(
        AiWalletService.getWallet(
          fetchBody: () async => throw failure(status, 'Unavailable'),
        ),
        throwsA(isA<ApiException>()),
      );
    }
    await expectLater(
      AiWalletService.getWallet(fetchBody: () async => 'invalid'),
      throwsFormatException,
    );
  });

  test('WhatsApp not-connected response becomes a normal status', () async {
    final summary = await CreditBalancesService.whatsapp(
      'hotel-1',
      fetchBilling: (hid) async {
        expect(hid, 'hotel-1');
        throw failure(404, 'WhatsApp Account not connected');
      },
    );
    expect(summary.value, 'Not connected');
  });

  test(
    'other WhatsApp failures still surface; missing hotel makes no request',
    () async {
      for (final message in ["Route doesn't exist", 'Not resolved ndid']) {
        await expectLater(
          CreditBalancesService.whatsapp(
            'hotel-1',
            fetchBilling: (_) async {
              throw failure(404, message);
            },
          ),
          throwsA(isA<ApiException>()),
        );
      }
      final summary = await CreditBalancesService.whatsapp(
        '',
        fetchBilling: (_) async {
          fail('No billing call should be made without a hotel');
        },
      );
      expect(summary.value, 'Select a hotel');
    },
  );
}
