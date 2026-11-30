// ============================================================
// LEAD ACTIONS SERVICE (Leads header: Add lead, Export, Import CSV)
//
//   createLead  : POST nexon /eazotel/addcontacts
//   importBatch : POST gian  /api/v1/leads/import?hid=  (JSON list)
//   sendExportOtp / verifyExportOtp : POST gian /api/v1/otp/...
//   exportLeads : GET  gian  /api/v1/leads/get?hid=&is_export=excel
//
// Web: redux/api/leadsApi.js. Real JSON checked for the export only;
// add / import / otp answers are read from the web + gian code.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

class LeadActionsService {
  LeadActionsService._();

  static dynamic _decode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// Returns null when saved, else the reason to show.
  /// Some endpoints answer 200 with a false flag instead of an error status.
  static Future<String?> createLead(Map<String, dynamic> body) async {
    final response = await ApiClient.post(
      LeadsApiEndpoint.addLead,
      body: body,
      authenticated: true,
      baseUrl: BaseUrl.production,
    );

    final json = _decode(response.body);
    if (json is! Map) return null;

    final flag = json['Status'] ?? json['status'] ?? json['success'];
    if (flag != false) return null;

    return (json['Message'] ?? json['message'] ?? 'Could not add the lead.')
        .toString();
  }

  static Future<void> importBatch({
    required String hid,
    required List<Map<String, dynamic>> leads,
  }) async {
    await ApiClient.post(
      '${LeadsApiEndpoint.importLeads}?hid=${Uri.encodeQueryComponent(hid)}',
      body: leads,
      authenticated: true,
      baseUrl: BaseUrl.production2,
      timeout: const Duration(seconds: 60),
    );
  }

  /// false = the server could not queue the code
  static Future<bool> sendExportOtp(String hid) async {
    final response = await ApiClient.post(
      '${LeadsApiEndpoint.sendExportOtp}?hid=${Uri.encodeQueryComponent(hid)}',
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    final json = _decode(response.body);
    final result = json is Map ? json['result'] : null;
    return !(result is Map && result['success'] == false);
  }

  static Future<bool> verifyExportOtp({
    required String ndid,
    required String otp,
  }) async {
    final response = await ApiClient.post(
      LeadsApiEndpoint.verifyExportOtp,
      body: {'ndid': ndid, 'otp': otp},
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    final json = _decode(response.body);
    final result = json is Map ? json['result'] : null;
    if (result is! Map || result['success'] != true) return false;

    final docs = result['docs'];
    return docs is Map && docs['response'] == true;
  }

  /// Every lead of the hotel in the period, newest first. No paging.
  /// from + to go together; the server ignores the range without both.
  static Future<List<Map<String, dynamic>>> exportLeads({
    required String hid,
    DateTime? from,
    DateTime? to,
  }) async {
    var url =
        '${LeadsApiEndpoint.getLeads}'
        '?hid=${Uri.encodeQueryComponent(hid)}&is_export=excel';
    if (from != null && to != null) {
      url +=
          '&from=${Uri.encodeQueryComponent(from.toUtc().toIso8601String())}'
          '&to=${Uri.encodeQueryComponent(to.toUtc().toIso8601String())}';
    }

    final response = await ApiClient.get(
      url,
      authenticated: true,
      baseUrl: BaseUrl.production2,
      timeout: const Duration(seconds: 120),
    );

    final json = _decode(response.body);
    final result = json is Map ? json['result'] : null;
    final docs = result is Map ? result['docs'] : null;
    final leads = docs is Map ? docs['leads'] : null;
    if (leads is! List) return const [];

    return leads
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
