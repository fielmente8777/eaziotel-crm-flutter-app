// ============================================================
// AI WALLET SERVICE  (web: redux/api/aiCreditsApi.js)
// The only file that talks to the server for the wallet.
// gian answers {success, responseMessage, result} and, on an error,
// {success: false, responseMessage, code}.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/ai_wallet_models.dart';
import '../models/ai_wallet_preview.dart';

class AiWalletService {
  AiWalletService._();

  // ============================================================
  // HELPERS
  // ============================================================

  /// A missing result is an invalid response, not an empty wallet.
  static Map<String, dynamic> _result(String body) {
    final json = jsonDecode(body);
    final result = json is Map ? json['result'] : null;
    if (json is! Map || json['success'] == false || result is! Map) {
      throw ApiException(
        message: 'Could not read the wallet response. Please try again.',
        type: ApiExceptionType.unknown,
        responseBody: body,
      );
    }
    return Map<String, dynamic>.from(result);
  }

  /// The server's own message ("Package not found" ...), else [fallback]
  static String errorText(Object e, String fallback) {
    if (e is! ApiException) return fallback;
    if (e.statusCode == 404) {
      return 'AI credits are currently unavailable. Please try again later.';
    }
    try {
      final json = jsonDecode(e.responseBody ?? '');
      final message = json is Map ? '${json['responseMessage'] ?? ''}' : '';
      if (message.trim().isNotEmpty) return message.trim();
    } catch (_) {}
    return e.message.trim().isEmpty ? fallback : e.message;
  }

  // ============================================================
  // WALLET
  // ============================================================

  static Future<AiWalletData> getWallet({
    Future<String> Function()? fetchBody,
  }) async {
    try {
      final body =
          await (fetchBody ??
              () async => (await ApiClient.get(
                AiWalletApiEndpoint.wallet,
                baseUrl: BaseUrl.production2,
              )).body)();
      return AiWalletData.fromJson(_result(body));
    } on ApiException catch (e) {
      // Match the reference web's 404 fallback, explicitly flagged as a demo.
      if (e.statusCode == 404) return aiWalletPreview();
      rethrow;
    }
  }

  /// Newest first. [page] starts at 1.
  static Future<CreditTransactionPage> getTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await ApiClient.get(
      '${AiWalletApiEndpoint.transactions}?page=$page&limit=$limit',
      baseUrl: BaseUrl.production2,
    );
    return CreditTransactionPage.fromJson(_result(response.body));
  }

  // ============================================================
  // RECHARGE (Razorpay)
  // ============================================================

  /// Step 1: the server makes a Razorpay order for this package
  static Future<RechargeOrder> createRecharge(String packageId) async {
    final response = await ApiClient.post(
      AiWalletApiEndpoint.recharge,
      baseUrl: BaseUrl.production2,
      body: {'packageId': packageId},
    );
    return RechargeOrder.fromJson(_result(response.body));
  }

  /// Step 2: after paying, the server checks the payment with Razorpay and
  /// adds the credits. The app alone never adds credits.
  static Future<RechargeResult> verifyRecharge({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    final response = await ApiClient.post(
      AiWalletApiEndpoint.rechargeVerify,
      baseUrl: BaseUrl.production2,
      sensitive: true,
      body: {
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      },
    );
    return RechargeResult.fromJson(_result(response.body));
  }
}
