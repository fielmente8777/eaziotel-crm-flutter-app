import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/cms/models/cms_action_response_model.dart';
import 'package:eazotel/features/cms/models/website_data_response_model.dart';
import 'package:flutter/foundation.dart';

// ============================================================
// CMS SERVICE  (web: redux/api/cmsApi.js + sessionApi.js)
//
// Base URL : https://nexon.eazotel.com  (BaseUrl.production)
// Auth     : the token goes in the URL (GET) or the body (POST),
//            so `authenticated: false` (no Authorization header, like web)
// ============================================================

class CmsService {
  CmsService._();

  static const String _base = BaseUrl.production;

  static Future<String> _token() async =>
      await TokenStorage.getAccessToken() ?? '';

  // ============================================================
  // WEBSITE DATA (all CMS pages read from this)
  // ============================================================

  // GET https://nexon.eazotel.com/cms/get/navbar?id=<token>
  /// null when the account has no website yet
  static Future<WebsiteDataResponseModel?> getWebsiteData() async {
    final url = '$_base${CmsApiEndpoint.websiteData('<token>')}';
    try {
      final response = await ApiClient.get(
        CmsApiEndpoint.websiteData(await _token()),
        authenticated: false,
        baseUrl: _base,
      );
      // The body is large (all hotels + all images), so only its size is logged
      _log(
        'WEBSITE DATA API',
        url,
        response.statusCode,
        '(${response.body.length} chars)',
      );

      final data = jsonDecode(response.body);
      if (data is! Map) return null;
      return WebsiteDataResponseModel.fromJson(Map<String, dynamic>.from(data));
    } catch (e, stackTrace) {
      _logError('WEBSITE DATA API', url, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // PROFILE AND LINKS
  // ============================================================

  /// { Address, Phone, WhatsApp, NewsLetterText, city, email, Abouttext, logo }
  static Future<CmsActionResponseModel> saveFooter({
    required String hid,
    required Map<String, dynamic> body,
  }) => _save('SAVE FOOTER API', CmsApiEndpoint.footer, hid, body);

  /// { Facebook, Instagram, Twitter, Youtube, Linkedin, Tripadvisors }
  static Future<CmsActionResponseModel> saveSocialLinks({
    required String hid,
    required Map<String, dynamic> body,
  }) => _save('SAVE SOCIAL LINKS API', CmsApiEndpoint.socialLinks, hid, body);

  /// { Clarity, TagManager, Console, Pixel, Analytics, Pagespeed }
  static Future<CmsActionResponseModel> saveTrackingCodes({
    required String hid,
    required Map<String, dynamic> body,
  }) => _save(
    'SAVE TRACKING CODES API',
    CmsApiEndpoint.trackingCodes,
    hid,
    body,
    tokenKey: 'Token',
  );

  // ============================================================
  // GALLERY
  // ============================================================

  /// [operation]: "append" | "remove"
  static Future<CmsActionResponseModel> galleryImage({
    required String hid,
    required String operation,
    required String category,
    required String imageUrl,
  }) => _save('GALLERY IMAGE API', CmsApiEndpoint.galleryImage, hid, {
    'operation': operation,
    'category': category,
    'imageurl': imageUrl,
  });

  // ============================================================
  // OFFERS (the whole list is sent every time)
  // ============================================================

  static Future<CmsActionResponseModel> saveOffers({
    required String hid,
    required List<Map<String, dynamic>> offers,
  }) => _save('SAVE OFFERS API', CmsApiEndpoint.offers, hid, {'offer': offers});

  // ============================================================
  // EVENTS
  // ============================================================

  /// { Heading, Text, Image, Date, Time, Location, BookingUrl }
  static Future<CmsActionResponseModel> addEvent({
    required String hid,
    required Map<String, dynamic> event,
  }) => _save('ADD EVENT API', CmsApiEndpoint.events, hid, {
    'operation': 'append',
    ...event,
  });

  static Future<CmsActionResponseModel> deleteEvent({
    required String hid,
    required int index,
  }) => _save('DELETE EVENT API', CmsApiEndpoint.events, hid, {
    'operation': 'pop',
    'index': index,
  });

  // ============================================================
  // BLOGS (web has no delete)
  // ============================================================

  /// { Heading, Slug, Text (HTML), Image }
  static Future<CmsActionResponseModel> addBlog({
    required String hid,
    required Map<String, dynamic> blog,
  }) => _save('ADD BLOG API', CmsApiEndpoint.addBlog, hid, {
    'operation': 'append',
    ...blog,
  });

  // ============================================================
  // FAQ
  // ============================================================

  static Future<CmsActionResponseModel> addFaq({
    required String hid,
    required String question,
    required String answer,
  }) => _save('ADD FAQ API', CmsApiEndpoint.faq, hid, {
    'operation': 'append',
    'question': question,
    'answer': answer,
    'index': 0,
  });

  static Future<CmsActionResponseModel> deleteFaq({
    required String hid,
    required String question,
    required String answer,
    required int index,
  }) => _save('DELETE FAQ API', CmsApiEndpoint.faq, hid, {
    'operation': 'remove',
    'question': question,
    'answer': answer,
    'index': index,
  });

  // ============================================================
  // POLICIES (Privacy / Cancellation / TermsServices, saved together)
  // ============================================================

  static Future<CmsActionResponseModel> savePolicies({
    required String hid,
    required String privacy,
    required String cancellation,
    required String termsServices,
  }) => _save('SAVE POLICIES API', CmsApiEndpoint.policies, hid, {
    'Privacy': privacy,
    'Cancellation': cancellation,
    'TermsServices': termsServices,
  });

  // ============================================================
  // IMAGE UPLOAD
  // ============================================================

  // POST https://nexon.eazotel.com/upload/file/image  -> { Image: url }
  static Future<CmsActionResponseModel> uploadImage({
    required String base64Image,
  }) async {
    final url = '$_base${CmsApiEndpoint.uploadImage}';
    try {
      final response = await ApiClient.post(
        CmsApiEndpoint.uploadImage,
        body: {'token': await _token(), 'image': base64Image},
        authenticated: false,
        baseUrl: _base,
        timeout: const Duration(seconds: 90),
      );
      _log('UPLOAD IMAGE API', url, response.statusCode, response.body);
      return CmsActionResponseModel.fromJson(_decode(response.body));
    } catch (e, stackTrace) {
      _logError('UPLOAD IMAGE API', url, e, stackTrace);
      rethrow;
    }
  }

  // ============================================================
  // REQUEST + LOG
  // ============================================================

  /// POST { token, hid, ...body }
  static Future<CmsActionResponseModel> _save(
    String title,
    String endpoint,
    String hid,
    Map<String, dynamic> body, {
    String tokenKey = 'token',
  }) async {
    final url = '$_base$endpoint';
    try {
      final response = await ApiClient.post(
        endpoint,
        body: {tokenKey: await _token(), 'hid': hid, ...body},
        authenticated: false,
        baseUrl: _base,
      );
      _log(title, url, response.statusCode, response.body);
      return CmsActionResponseModel.fromJson(_decode(response.body));
    } catch (e, stackTrace) {
      _logError(title, url, e, stackTrace);
      rethrow;
    }
  }

  static Map<String, dynamic> _decode(String body) {
    final data = jsonDecode(body);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  static void _log(String title, String url, int status, String body) {
    debugPrint('');
    debugPrint('==================================================');
    debugPrint('🌐 $title');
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
