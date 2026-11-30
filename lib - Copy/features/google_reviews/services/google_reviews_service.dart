// ============================================================
// GOOGLE REVIEWS SERVICE (web: redux/api/gbpApi.js)
// The server finds the account from the login token, so there is no hid here.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/google_review_models.dart';

class GoogleReviewsService {
  GoogleReviewsService._();

  static dynamic _decode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// 404 = nothing connected, same as an empty list on web
  static Future<List<GbpLocation>> getLocations() async {
    try {
      final response = await ApiClient.get(
        GbpApiEndpoint.locations,
        baseUrl: BaseUrl.production2,
      );
      final json = _decode(response.body);
      final data = json is Map ? json['data'] : null;
      if (data is! List) return const [];

      return data
          .whereType<Map>()
          .map((e) => GbpLocation.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.locationId.isNotEmpty)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  static Future<GbpReviewPage> getReviews({
    required String locationId,
    required String filter,
    required int page,
    int limit = 20,
  }) async {
    final response = await ApiClient.get(
      GbpApiEndpoint.reviews(locationId, filter, page, limit),
      baseUrl: BaseUrl.production2,
    );
    return GbpReviewPage.fromJson(_decode(response.body));
  }

  static Future<void> syncLocations() =>
      ApiClient.post(GbpApiEndpoint.syncAccounts, baseUrl: BaseUrl.production2);

  static Future<void> syncReviews(String locationId) => ApiClient.post(
    GbpApiEndpoint.syncReviews(locationId),
    baseUrl: BaseUrl.production2,
  );

  /// The server also keeps this text as the review's draft
  static Future<String> generateReply(String reviewId) async {
    final response = await ApiClient.post(
      GbpApiEndpoint.generateReply(reviewId),
      baseUrl: BaseUrl.production2,
    );
    final json = _decode(response.body);
    final data = json is Map ? json['data'] : null;
    return data is Map ? data['aiReply']?.toString().trim() ?? '' : '';
  }

  /// Posts the reply on Google
  static Future<void> postReply(String reviewId, String text) => ApiClient.post(
    GbpApiEndpoint.postReply(reviewId),
    body: {'replyText': text},
    baseUrl: BaseUrl.production2,
  );

  static Future<GbpAutopilot> getAutopilot(String locationId) async {
    final response = await ApiClient.get(
      GbpApiEndpoint.autopilot(locationId),
      baseUrl: BaseUrl.production2,
    );
    return _autopilot(response.body);
  }

  static Future<GbpAutopilot> updateAutopilot(
    String locationId,
    Map<String, dynamic> changes,
  ) async {
    final response = await ApiClient.patch(
      GbpApiEndpoint.autopilot(locationId),
      body: changes,
      baseUrl: BaseUrl.production2,
    );
    return _autopilot(response.body);
  }

  static GbpAutopilot _autopilot(String body) {
    final json = _decode(body);
    final data = json is Map ? json['data'] : null;
    return data is Map
        ? GbpAutopilot.fromJson(Map<String, dynamic>.from(data))
        : const GbpAutopilot();
  }

  /// Google sign-in page for this account
  static Future<String> getConnectUrl(String ndid) async {
    final response = await ApiClient.get(
      GbpApiEndpoint.connect(ndid),
      authenticated: false,
      baseUrl: BaseUrl.production2,
    );
    final json = _decode(response.body);
    return json is Map ? json['googleAuthUrl']?.toString() ?? '' : '';
  }
}
