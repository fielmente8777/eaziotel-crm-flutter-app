import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/contacts/models/contact_action_response_model.dart';
import 'package:eazotel/features/contacts/models/contacts_response_model.dart';
import 'package:flutter/foundation.dart';

// ============================================================
// CONTACTS SERVICE
//
// Base URL : https://nexon.eazotel.com   (BaseUrl.production)
// Auth     : Authorization: Bearer <login token>
//            (authenticated: true -> ApiClient adds it from TokenStorage)
// ============================================================

class ContactsService {
  ContactsService._();

  // ============================================================
  // GET CONTACTS
  // GET https://nexon.eazotel.com/contact
  // ============================================================

  static Future<ContactsResponseModel> getContacts() async {
    const String endpoint = ContactsApiEndpoint.contacts;
    const String fullUrl = '${BaseUrl.production}$endpoint';

    try {
      final response = await ApiClient.get(
        endpoint,
        authenticated: true,
        baseUrl: BaseUrl.production,
      );

      debugPrint('');
      debugPrint('==================================================');
      debugPrint('📇 CONTACTS API');
      debugPrint('==================================================');
      debugPrint('URL: $fullUrl');
      debugPrint('STATUS: ${response.statusCode}');
      debugPrint('BODY: ${response.body}');
      debugPrint('==================================================');

      // JSON decode
      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;

      // JSON → Model
      return ContactsResponseModel.fromJson(json);
    } catch (e, stackTrace) {
      _logError('CONTACTS API', fullUrl, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // ADD CONTACT
  // POST https://nexon.eazotel.com/contact
  // Body: { name, email, phone, added_from }
  // ============================================================

  static Future<ContactActionResponseModel> addContact({
    required Map<String, dynamic> body,
  }) async {
    const String endpoint = ContactsApiEndpoint.contacts;
    const String fullUrl = '${BaseUrl.production}$endpoint';

    try {
      final response = await ApiClient.post(
        endpoint,
        body: body,
        authenticated: true,
        baseUrl: BaseUrl.production,
      );

      _log('ADD CONTACT API', fullUrl, response.statusCode, response.body);

      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;

      return ContactActionResponseModel.fromJson(json);
    } catch (e, stackTrace) {
      _logError('ADD CONTACT API', fullUrl, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // UPDATE CONTACT
  // PUT https://nexon.eazotel.com/contact/<id>
  // Body: { name, email, phone, added_from }
  // ============================================================

  static Future<ContactActionResponseModel> updateContact({
    required String id,
    required Map<String, dynamic> body,
  }) async {
    final String endpoint = ContactsApiEndpoint.contact(id);
    final String fullUrl = '${BaseUrl.production}$endpoint';

    try {
      final response = await ApiClient.put(
        endpoint,
        body: body,
        authenticated: true,
        baseUrl: BaseUrl.production,
      );

      _log('UPDATE CONTACT API', fullUrl, response.statusCode, response.body);

      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;

      return ContactActionResponseModel.fromJson(json);
    } catch (e, stackTrace) {
      _logError('UPDATE CONTACT API', fullUrl, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // DELETE CONTACT
  // DELETE https://nexon.eazotel.com/contact/<id>
  // ============================================================

  static Future<ContactActionResponseModel> deleteContact({
    required String id,
  }) async {
    final String endpoint = ContactsApiEndpoint.contact(id);
    final String fullUrl = '${BaseUrl.production}$endpoint';

    try {
      final response = await ApiClient.delete(
        endpoint,
        authenticated: true,
        baseUrl: BaseUrl.production,
      );

      _log('DELETE CONTACT API', fullUrl, response.statusCode, response.body);

      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;

      return ContactActionResponseModel.fromJson(json);
    } catch (e, stackTrace) {
      _logError('DELETE CONTACT API', fullUrl, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // LOGS
  // ============================================================

  static void _log(String title, String url, int status, String body) {
    debugPrint('');
    debugPrint('==================================================');
    debugPrint('📇 $title');
    debugPrint('==================================================');
    debugPrint('URL: $url');
    debugPrint('STATUS: $status');
    debugPrint('BODY: $body');
    debugPrint('==================================================');
  }

  static void _logError(
    String title,
    String url,
    Object e,
    StackTrace stackTrace,
  ) {
    debugPrint('');
    debugPrint('==================================================');
    debugPrint('❌ $title ERROR');
    debugPrint('==================================================');
    debugPrint('URL: $url');
    debugPrint('ERROR: $e');
    debugPrint('STACK: $stackTrace');
    debugPrint('==================================================');
  }
}
