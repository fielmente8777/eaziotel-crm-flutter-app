// ============================================================
// CHANNEL CONNECT  (inbox "Connect WhatsApp" / "Connect Instagram")
// Web: hooks/useWhatsAppSignup.js (old popup flow), InstagramDM.jsx
// handleConnect + DebugDialog, hooks/useCoexistenceImport.js.
//
// The phone can't run Meta's JS SDK, so it uses the backend's redirect flow
// (same as the web's fallback): the Meta page opens in an in-app browser tab,
// Meta sends the code to gian, gian saves the account. When the user comes
// back to the app, the screen reloads and sees whether it is connected.
// ============================================================

import 'dart:async';
import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/coexistence_import.dart';

class ChannelConnectService {
  ChannelConnectService._();

  static Map<String, dynamic> _result(String body) {
    final decoded = jsonDecode(body);
    final result = decoded is Map ? decoded['result'] : null;
    return result is Map ? Map<String, dynamic>.from(result) : {};
  }

  static Map<String, dynamic> _docs(String body) {
    final docs = _result(body)['docs'];
    return docs is Map ? Map<String, dynamic>.from(docs) : {};
  }

  // ============================================================
  // WHATSAPP
  // ============================================================

  /// Meta's signup page. [businessApp] = keep the number on the WhatsApp
  /// Business app too (coexistence): Meta then asks for that phone.
  static Future<String> whatsappSignupUrl({
    required String hid,
    required String ndid,
    bool businessApp = false,
  }) async {
    final r = await ApiClient.post(
      '${WhatsappApiEndpoint.metaConnect}'
      '?ndid=${Uri.encodeQueryComponent(ndid)}'
      '&hid=${Uri.encodeQueryComponent(hid)}&popup=true',
      baseUrl: BaseUrl.production2,
    );
    final url = _docs(r.body)['signupUrl']?.toString() ?? '';
    if (url.isEmpty) {
      throw Exception('Could not start the WhatsApp connection.');
    }
    return businessApp ? withBusinessApp(url) : url;
  }

  /// Adds featureType "whatsapp_business_app_onboarding" to the `extras` of
  /// the signup URL (what the web's coexistence button asks Meta for)
  static String withBusinessApp(String url) {
    final uri = Uri.parse(url);
    final params = Map<String, String>.from(uri.queryParameters);
    Map<String, dynamic> extras = {};
    try {
      final raw = params['extras'];
      if (raw != null && raw.isNotEmpty) {
        extras = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {}
    extras['featureType'] = 'whatsapp_business_app_onboarding';
    extras['sessionInfoVersion'] ??= '3';
    params['extras'] = jsonEncode(extras);
    return uri.replace(queryParameters: params).toString();
  }

  static Future<CoexistenceImport> coexistenceStatus(String hid) async {
    final r = await ApiClient.get(
      '${WhatsappApiEndpoint.coexistenceImport}?hid=$hid',
      baseUrl: BaseUrl.production2,
    );
    return CoexistenceImport.fromJson(_docs(r.body));
  }

  static Future<void> startCoexistenceImport(String hid, ImportType type) =>
      ApiClient.post(
        '${WhatsappApiEndpoint.coexistenceImport}?hid=$hid',
        body: {'type': type.name},
        baseUrl: BaseUrl.production2,
      );

  /// [type] contacts | messages; paused false = resume
  static Future<void> pauseCoexistenceImport(
    String hid,
    ImportType type,
    bool paused,
  ) => ApiClient.post(
    '${WhatsappApiEndpoint.coexistenceImportPause}?hid=$hid',
    body: {'type': type.name, 'paused': paused},
    baseUrl: BaseUrl.production2,
  );

  // ============================================================
  // INSTAGRAM
  // ============================================================

  /// Facebook login: tick the Page and its Instagram business account
  static Future<String> instagramAuthUrl({
    required String hid,
    required String ndid,
  }) async {
    final r = await ApiClient.get(
      InstagramApiEndpoint.metaStart(
        Uri.encodeQueryComponent(ndid),
        Uri.encodeQueryComponent(hid),
      ),
      baseUrl: BaseUrl.production2,
      authenticated: false,
    );
    final url = _docs(r.body)['authUrl']?.toString() ?? '';
    if (url.isEmpty) {
      throw Exception('Could not start the Facebook connection.');
    }
    return url;
  }

  /// What is connected, webhook fields, permissions (shown as JSON)
  static Future<Object?> instagramDebug(String hid) async {
    final r = await ApiClient.get(
      InstagramApiEndpoint.debug(hid),
      baseUrl: BaseUrl.production2,
    );
    final decoded = jsonDecode(r.body);
    return decoded is Map ? decoded['result'] : decoded;
  }

  /// Subscribes the connected Pages to DM webhooks (keeps leadgen)
  static Future<Object?> instagramSubscribe(String hid) async {
    final r = await ApiClient.post(
      InstagramApiEndpoint.subscribe(hid),
      baseUrl: BaseUrl.production2,
    );
    return _result(r.body)['results'];
  }

  // ============================================================
  // META PAGE IN THE BROWSER
  // ============================================================

  /// Facebook login for Instagram. gian (app=1) ends on eazotel://meta-connect,
  /// which closes the tab and brings the app back by itself.
  /// [freshAccount] = a private tab without the saved Facebook login, so
  /// another Facebook account can sign in ("Continue as ..." is skipped).
  /// true = Meta finished, false = closed before the end (or an old backend
  /// that still goes to the dashboard: the caller checks again anyway).
  static Future<bool> loginWithMeta(
    String url, {
    bool freshAccount = false,
  }) async {
    try {
      final result = await FlutterWebAuth2.authenticate(
        url: url,
        callbackUrlScheme: 'eazotel',
        options: FlutterWebAuth2Options(preferEphemeral: freshAccount),
      );
      return Uri.tryParse(result)?.queryParameters['status'] == 'connected';
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') return false;
      // no browser that can do it: the old way (plain tab)
      if (!await openAndWaitForReturn(url)) rethrow;
      return false;
    }
  }

  /// Opens [url] in an in-app browser tab and completes when the user is
  /// back in the app (tab closed). false = the browser could not open.
  static Future<bool> openAndWaitForReturn(String url) async {
    final back = Completer<void>();
    var left = false;
    final listener = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) {
          left = true;
        } else if (state == AppLifecycleState.resumed &&
            left &&
            !back.isCompleted) {
          back.complete();
        }
      },
    );
    try {
      var opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.inAppBrowserView,
      );
      if (!opened) {
        opened = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      }
      if (!opened) return false;
      // nobody stays on Meta's pages this long: stop waiting
      await back.future.timeout(const Duration(minutes: 20), onTimeout: () {});
      return true;
    } finally {
      listener.dispose();
    }
  }
}
