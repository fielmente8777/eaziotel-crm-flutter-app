import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/booking_engine/models/booking_action_response_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_calendar_response_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_engine_details_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_packages_response_model.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:flutter/foundation.dart';

// ============================================================
// BOOKING ENGINE SERVICE  (web: redux/api/bookingEngineApi.js)
//
// Base URL : https://nexon.eazotel.com  (BaseUrl.production)
// Auth     : these APIs read the login token from the URL or the body,
//            so `authenticated: false` (no Authorization header, like web)
// ============================================================

class BookingEngineService {
  BookingEngineService._();

  static const String _base = BaseUrl.production;

  static Future<String> _token() async =>
      await TokenStorage.getAccessToken() ?? '';

  // ============================================================
  // ROOMS
  // ============================================================

  // GET https://nexon.eazotel.com/room/<token>/<hid>
  static Future<BookingRoomsResponseModel> getRooms({
    required String hid,
  }) async {
    final json = await _get(
      'ROOMS API',
      BookingEngineApiEndpoint.rooms(await _token(), hid),
    );
    return BookingRoomsResponseModel.fromJson(json);
  }

  // POST https://nexon.eazotel.com/room/create/<token>
  static Future<BookingActionResponseModel> createRoom({
    required Map<String, dynamic> body,
  }) async {
    final json = await _post(
      'CREATE ROOM API',
      BookingEngineApiEndpoint.createRoom(await _token()),
      body,
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // POST https://nexon.eazotel.com/room/delete/<roomType>
  static Future<BookingActionResponseModel> deleteRoom({
    required String hid,
    required String roomType,
  }) async {
    final json = await _post(
      'DELETE ROOM API',
      BookingEngineApiEndpoint.deleteRoom(roomType),
      {'token': await _token(), 'hId': hid},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // POST https://nexon.eazotel.com/upload/file/image  -> { Image: url }
  static Future<BookingActionResponseModel> uploadImage({
    required String base64Image,
  }) async {
    final json = await _post(
      'UPLOAD IMAGE API',
      BookingEngineApiEndpoint.uploadImage,
      {'token': await _token(), 'image': base64Image},
      logBody: false, // the body is a whole image
      timeout: const Duration(seconds: 90),
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // ============================================================
  // INVENTORY / PRICES (one week)
  // ============================================================

  /// [date] + [operation] ("next" / "prev") move to another week;
  /// without them the current week comes back.
  static Future<BookingCalendarResponseModel> getInventory({
    required String hid,
    String? date,
    String? operation,
  }) async {
    final token = await _token();
    final json = date == null
        ? await _get(
            'INVENTORY API',
            BookingEngineApiEndpoint.inventory(token, hid),
          )
        : await _post(
            'INVENTORY NEXT/PREV API',
            BookingEngineApiEndpoint.inventoryNextPrev(token, hid),
            {'date': date, 'operation': operation ?? 'next'},
          );
    return BookingCalendarResponseModel.fromJson(json, key: 'Inventory');
  }

  static Future<BookingCalendarResponseModel> getPrices({
    required String hid,
    String? date,
    String? operation,
  }) async {
    final token = await _token();
    final json = date == null
        ? await _get('PRICES API', BookingEngineApiEndpoint.prices(token, hid))
        : await _post(
            'PRICES NEXT/PREV API',
            BookingEngineApiEndpoint.pricesNextPrev(token),
            {'date': date, 'operation': operation ?? 'next', 'hId': hid},
          );
    return BookingCalendarResponseModel.fromJson(json, key: 'Prices');
  }

  /// [values]: { roomTypeId: { date: value } }
  static Future<BookingActionResponseModel> saveInventory({
    required String hid,
    required Map<String, Map<String, String>> values,
  }) async {
    final json = await _post(
      'SAVE INVENTORY API',
      BookingEngineApiEndpoint.saveInventory,
      {'token': await _token(), 'hId': hid, 'bulkinventory': values},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  static Future<BookingActionResponseModel> savePrices({
    required String hid,
    required Map<String, Map<String, String>> values,
  }) async {
    final json = await _post(
      'SAVE PRICES API',
      BookingEngineApiEndpoint.savePrices,
      {'token': await _token(), 'hId': hid, 'bulkprice': values},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // ============================================================
  // PRICE (MEAL) PACKAGES
  // ============================================================

  static Future<MealPackagesResponseModel> getMealPackages({
    required String hid,
  }) async {
    final json = await _get(
      'MEAL PACKAGES API',
      BookingEngineApiEndpoint.mealPackages(await _token(), hid),
    );
    return MealPackagesResponseModel.fromJson(json);
  }

  /// [body] without token / hId (added here). packageImage = base64 list.
  static Future<BookingActionResponseModel> createMealPackage({
    required String hid,
    required Map<String, dynamic> body,
  }) async {
    final json = await _post(
      'CREATE MEAL PACKAGE API',
      BookingEngineApiEndpoint.createMealPackage,
      {'token': await _token(), 'hId': hid, ...body},
      logBody: false,
      timeout: const Duration(seconds: 90),
    );
    return BookingActionResponseModel.fromJson(json);
  }

  static Future<BookingActionResponseModel> deleteMealPackage({
    required String hid,
    required String planId,
  }) async {
    final json = await _post(
      'DELETE MEAL PACKAGE API',
      BookingEngineApiEndpoint.deleteMealPackage,
      {'token': await _token(), 'hId': hid, 'planId': planId},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // ============================================================
  // ADS PACKAGES
  // ============================================================

  static Future<AdPackagesResponseModel> getAdPackages({
    required String hid,
  }) async {
    final json = await _get(
      'AD PACKAGES API',
      BookingEngineApiEndpoint.adPackages(await _token(), hid),
    );
    return AdPackagesResponseModel.fromJson(json);
  }

  static Future<BookingActionResponseModel> createAdPackage({
    required String hid,
    required Map<String, dynamic> body,
  }) async {
    final json = await _post(
      'CREATE AD PACKAGE API',
      BookingEngineApiEndpoint.createAdPackage,
      {'token': await _token(), 'hId': hid, ...body},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  static Future<BookingActionResponseModel> deleteAdPackage({
    required String hid,
    required String packageId,
  }) async {
    final json = await _post(
      'DELETE AD PACKAGE API',
      BookingEngineApiEndpoint.deleteAdPackage,
      {'token': await _token(), 'hId': hid, 'packageId': packageId},
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // ============================================================
  // CUSTOMIZATION
  // ============================================================

  static Future<EngineDetailsResponseModel> getEngineDetails({
    required String hid,
  }) async {
    final json = await _get(
      'ENGINE DETAILS API',
      BookingEngineApiEndpoint.engineDetails(await _token(), hid),
    );
    return EngineDetailsResponseModel.fromJson(json);
  }

  /// Note: this one wants "Token" with a capital T
  static Future<BookingActionResponseModel> saveEngineColors({
    required String hid,
    required String backgroundColor,
    required String boardColor,
    required String buttonColor,
  }) async {
    final json = await _post(
      'SAVE ENGINE COLORS API',
      BookingEngineApiEndpoint.saveEngineColors,
      {
        'Token': await _token(),
        'hId': hid,
        'BackgroundColor': backgroundColor,
        'BoardColor': boardColor,
        'ButtonColor': buttonColor,
      },
    );
    return BookingActionResponseModel.fromJson(json);
  }

  // ============================================================
  // REQUEST + LOG
  // ============================================================

  static Future<Map<String, dynamic>> _get(
    String title,
    String endpoint,
  ) async {
    final url = '$_base${_hideToken(endpoint)}';
    try {
      final response = await ApiClient.get(
        endpoint,
        authenticated: false,
        baseUrl: _base,
      );
      _log(title, url, response.statusCode, response.body);
      return _decode(response.body);
    } catch (e, stackTrace) {
      _logError(title, url, e, stackTrace);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> _post(
    String title,
    String endpoint,
    Map<String, dynamic> body, {
    bool logBody = true,
    Duration? timeout,
  }) async {
    final url = '$_base${_hideToken(endpoint)}';
    try {
      final response = await ApiClient.post(
        endpoint,
        body: body,
        authenticated: false,
        baseUrl: _base,
        timeout: timeout,
      );
      _log(
        title,
        url,
        response.statusCode,
        logBody ? response.body : '(not logged)',
      );
      return _decode(response.body);
    } catch (e, stackTrace) {
      _logError(title, url, e, stackTrace);
      rethrow;
    }
  }

  static Map<String, dynamic> _decode(String body) {
    final data = jsonDecode(body);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  /// Keeps the login token out of our own logs
  static String _hideToken(String endpoint) =>
      endpoint.replaceAll(RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+'), '<token>');

  static void _log(String title, String url, int status, String body) {
    debugPrint('');
    debugPrint('==================================================');
    debugPrint('🛏️ $title');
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
