// ============================================================
// PROFILE SETTING SERVICE
//
// API calls for the Settings > Profile tab. Only this file talks to the server.
//   changePassword : POST /eazotel/edit/password
//   updateMarketingEmail : PUT /api/v1/profile/marketing-email
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/dashboard_screen/models/HotelIdProfileResponseModel%20.dart';
import 'package:flutter/foundation.dart';

import '../models/change_password_result.dart';

/// All API calls for the Settings > Profile tab are here.
/// The controller only holds the state; this class talks to the server.
class ProfileSettingService {
  /// POST /eazotel/edit/password
  /// body: {"token": "..", "oldAccessId": "..", "newAccessId": ".."}
  Future<ChangePasswordResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await TokenStorage.getAccessToken();

    if (token == null || token.isEmpty) {
      return const ChangePasswordResult.failure('Please log in again');
    }

    try {
      final response = await ApiClient.post(
        AuthApiEndpoint.changePassword,
        authenticated: false,
        body: {
          'token': token,
          'oldAccessId': currentPassword,
          'newAccessId': newPassword,
        },
      );

      return ChangePasswordResult.fromJson(_decode(response.body));
    } on ApiException catch (e) {
      final message = ChangePasswordResult.fromJson(
        _decode(e.responseBody ?? ''),
      ).message;

      return ChangePasswordResult.failure(message ?? e.message);
    }
  }

  /// PUT /api/v1/profile/marketing-email  {"marketingEmail": ".."}
  /// Returns the address the server saved.
  Future<String> updateMarketingEmail(String email) async {
    final response = await ApiClient.put(
      AuthApiEndpoint.marketingEmail,
      body: {'marketingEmail': email},
      authenticated: true,
      baseUrl: BaseUrl.production2,
    );

    final json = _decode(response.body);
    final result = json['result'];
    final saved = result is Map ? result['marketingEmail']?.toString() : null;

    return saved == null || saved.isEmpty ? email : saved;
  }

  // ============================================================
  // HOTEL LOCATIONS  (same as the web dashboard)
  //   add    : POST   /api/v1/profile/hotels          { hotelId, local, ... }
  //   edit   : PUT    /api/v1/profile/hotels/<id>     { local, city, ... }
  //   delete : DELETE /api/v1/profile/hotels/<id>
  // The answer has the full new list (null = no list came)
  // ============================================================

  Future<List<HotelModel>?> addHotel({
    required String hotelId,
    required Map<String, String> fields,
  }) => _hotelCall(
    'ADD HOTEL',
    () => ApiClient.post(
      AuthApiEndpoint.profileHotels,
      body: {'hotelId': hotelId, ...fields},
      baseUrl: BaseUrl.production2,
    ),
  );

  Future<List<HotelModel>?> updateHotel({
    required String hotelId,
    required Map<String, String> fields,
  }) => _hotelCall(
    'UPDATE HOTEL',
    () => ApiClient.put(
      AuthApiEndpoint.profileHotel(hotelId),
      body: fields,
      baseUrl: BaseUrl.production2,
    ),
  );

  Future<List<HotelModel>?> deleteHotel(String hotelId) => _hotelCall(
    'DELETE HOTEL',
    () => ApiClient.delete(
      AuthApiEndpoint.profileHotel(hotelId),
      baseUrl: BaseUrl.production2,
    ),
  );

  Future<List<HotelModel>?> _hotelCall(
    String tag,
    Future<dynamic> Function() call,
  ) async {
    final response = await call();

    debugPrint('');
    debugPrint('==================================================');
    debugPrint('🏨 $tag API');
    debugPrint('==================================================');
    debugPrint('URL: ${response.request?.url}');
    debugPrint('STATUS: ${response.statusCode}');
    debugPrint('BODY: ${response.body}');
    debugPrint('==================================================');

    final json = _decode(response.body);

    // Some APIs send success:false even with a 200
    if (json['success'] == false) {
      throw Exception(
        '${json['responseMessage'] ?? json['message'] ?? 'Request failed'}',
      );
    }

    final result = json['result'];
    final hotels = result is Map ? result['hotels'] : null;
    if (hotels is! Map) return null;

    return [
      for (final entry in hotels.entries)
        if (entry.value is Map)
          HotelModel.fromJson(
            '${entry.key}',
            Map<String, dynamic>.from(entry.value as Map),
          ),
    ];
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final data = jsonDecode(body);

      return data is Map ? Map<String, dynamic>.from(data) : {};
    } catch (_) {
      return {};
    }
  }
}
