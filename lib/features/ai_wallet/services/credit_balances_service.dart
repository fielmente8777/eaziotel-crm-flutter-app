import 'dart:convert';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/seo/services/seo_service.dart';
import 'package:eazotel/features/setting_screen/integration/models/exotel_overview.dart';
import 'package:eazotel/features/setting_screen/integration/services/integration_setting_service.dart';
import 'package:eazotel/features/setting_screen/whatsapp/services/whatsapp_setting_service.dart';

class CreditBalanceSummary {
  const CreditBalanceSummary(this.value, this.caption);

  final String value;
  final String caption;
}

class CreditBalancesService {
  static Future<CreditBalanceSummary> whatsapp(
    String hid, {
    Future<Map<String, dynamic>> Function(String hid)? fetchBilling,
  }) async {
    if (hid.isEmpty) {
      return const CreditBalanceSummary(
        'Select a hotel',
        'Choose a hotel to see WhatsApp credits.',
      );
    }
    final Map<String, dynamic> data;
    try {
      data =
          await (fetchBilling ??
              (id) => WhatsappSettingService.getBilling(hid: id))(hid);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        dynamic body;
        try {
          body = jsonDecode(e.responseBody ?? '');
        } catch (_) {}
        final message = body is Map ? body['responseMessage'] : e.message;
        if ('$message'.trim().toLowerCase() ==
            'whatsapp account not connected') {
          return const CreditBalanceSummary(
            'Not connected',
            'Connect WhatsApp Business in Settings to see your balance.',
          );
        }
      }
      rethrow;
    }
    final wallet = data['wallet'];
    final balance = wallet is Map ? num.tryParse('${wallet['balance']}') : null;
    if (balance == null) {
      throw const FormatException('Missing WhatsApp balance');
    }
    return CreditBalanceSummary(
      exotelMoney(balance.toDouble(), '${data['currency'] ?? 'INR'}'),
      'WhatsApp messaging balance',
    );
  }

  static Future<CreditBalanceSummary> calls() async {
    final data = await IntegrationSettingService.getExotelOverview();
    if (data == null) throw const FormatException('Missing calling account');
    if (!data.connected) {
      return const CreditBalanceSummary(
        'Not connected',
        'Connect Exotel in Settings to see your balance.',
      );
    }
    final balance = data.balance;
    if (balance == null) {
      throw const FormatException('Calling balance unavailable');
    }
    return CreditBalanceSummary(
      exotelMoney(balance.amount, balance.currency),
      balance.toneLabel,
    );
  }

  static Future<CreditBalanceSummary> seo() async {
    final data = await SeoService.getSeoTokens();
    final balance = data.result.balance;
    if (data.success == false || balance == null) {
      throw const FormatException('Missing SEO balance');
    }
    return CreditBalanceSummary(
      '$balance credits',
      'For keyword tracking and rank scans',
    );
  }
}
