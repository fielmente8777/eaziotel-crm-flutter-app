// ============================================================
// PAYMENT GATEWAY SERVICE (web: redux/api/paymentApi.js)
// nexon reads the token from the body on these, not from the header.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';

import '../models/razorpay_payment.dart';

enum PaymentSearchType { order, payment }

class PaymentGatewayService {
  PaymentGatewayService._();

  static dynamic _decode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static Future<List<RazorpayPayment>> getPayments({
    required String hid,
    required int skip,
  }) async {
    final response = await ApiClient.post(
      PaymentGatewayEndpoint.payments,
      body: {
        'token': await TokenStorage.getAccessToken(),
        'hId': hid,
        'skip': '$skip',
      },
      authenticated: false,
      baseUrl: BaseUrl.production,
    );
    return parsePaymentPage(_decode(response.body));
  }

  static Future<List<RazorpayPayment>> findPayment({
    required String hid,
    required PaymentSearchType type,
    required String id,
  }) async {
    final isOrder = type == PaymentSearchType.order;
    final response = await ApiClient.post(
      isOrder
          ? PaymentGatewayEndpoint.findOrder
          : PaymentGatewayEndpoint.findPayment,
      body: {
        'token': await TokenStorage.getAccessToken(),
        'hId': hid,
        isOrder ? 'orderid' : 'payid': id,
      },
      authenticated: false,
      baseUrl: BaseUrl.production,
    );
    return parseFoundPayment(_decode(response.body));
  }

  /// Returns null when saved, else the reason to show. Not printed in the
  /// logs: the body has the secret key.
  static Future<String?> saveKeys({
    required String hid,
    required String type,
    required String apiKey,
    required String secretKey,
  }) async {
    final response = await ApiClient.post(
      PaymentGatewayEndpoint.saveKeys,
      body: {
        'Token': await TokenStorage.getAccessToken(),
        'hId': hid,
        'type': type,
        'API_KEY': apiKey,
        'SECRET_KEY': secretKey,
      },
      authenticated: false,
      baseUrl: BaseUrl.production,
      sensitive: true,
    );

    final json = _decode(response.body);
    if (json is! Map) return null;

    final flag = json['Status'] ?? json['status'] ?? json['success'];
    if (flag != false) return null;

    final message = json['Message'] ?? json['message'];
    return message?.toString() ??
        'Could not connect $type. Check the keys and try again.';
  }
}
