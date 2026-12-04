// ============================================================
// VIEW-ONLY SIGN-IN  (web: utils/session.js, utils/viewerAccess.js,
//                     utils/viewerRules.js, pages/Login/hooks/useLogin.js)
//
// A view-only login (made in Settings > Team > View-only) signs in on
// gian-new, not nexon. Its token is refused by nexon and gian, so while it
// is active every nexon / gian request goes through gian-new's read-only
// gateway:  https://gn.eazotel.com/api/v1/viewer/proxy/<core|node><path>
// The gateway swaps the token (path, query, body, header), lets reads
// through and answers 403 VIEW_ONLY to changes. 12 h session, no refresh.
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ViewerSession {
  ViewerSession._();

  static const String _key = 'viewer_session';
  static const String loginPath = '/api/v1/viewer/login';

  static bool _active = false;
  static String loginId = '';
  static String name = '';
  static String hotelName = '';
  static DateTime? expiresAt;

  /// true while a view-only login is signed in
  static bool get active => _active;

  static bool get expired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// App start: read the saved marker
  static Future<void> load() async {
    _reset();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return;
      _apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('VIEWER: saved session unreadable: $e');
    }
  }

  /// After a successful POST /api/v1/viewer/login (data part of the answer)
  static Future<void> start(Map<String, dynamic> data) async {
    final viewer = data['viewer'] is Map
        ? Map<String, dynamic>.from(data['viewer'] as Map)
        : <String, dynamic>{};
    final marker = {
      'loginId': viewer['loginId'],
      'name': viewer['name'],
      'hotelName': viewer['hotelName'],
      'expiresAt': data['expiresAt'],
    };
    _apply(marker);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(marker));
  }

  /// Logout / a normal login: back to the normal servers
  static Future<void> clear() async {
    _reset();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }

  static void _apply(Map<String, dynamic> m) {
    String s(Object? v) => v?.toString().trim() ?? '';
    loginId = s(m['loginId']);
    name = s(m['name']);
    hotelName = s(m['hotelName']);
    expiresAt = DateTime.tryParse(s(m['expiresAt']))?.toLocal();
    _active = true;
  }

  static void _reset() {
    _active = false;
    loginId = '';
    name = '';
    hotelName = '';
    expiresAt = null;
  }

  // ============================================================
  // GATEWAY
  // ============================================================

  /// The full URL for a request while a view-only login is active.
  /// nexon (core) and gian (node) go through the gateway; gian-new is
  /// called as is; other servers (GRM ...) are not served to viewers.
  static String url(String server, String endpoint) {
    final base = server.endsWith('/')
        ? server.substring(0, server.length - 1)
        : server;
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final gateway = '${BaseUrl.gianNew}/api/v1/viewer/proxy';
    if (base == _trim(BaseUrl.production)) return '$gateway/core$path';
    if (base == _trim(BaseUrl.production2)) return '$gateway/node$path';
    return '$base$path';
  }

  static String _trim(String s) =>
      s.endsWith('/') ? s.substring(0, s.length - 1) : s;

  // ============================================================
  // LOGIN ID RULES (web viewerRules.js)
  // ============================================================

  static final RegExp _shortId = RegExp(
    r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$',
    caseSensitive: false,
  );

  /// "who.hotel" (no @): only a view-only login looks like this
  static bool isViewerLoginId(String value) => _shortId.hasMatch(value.trim());

  /// A normal-looking email that failed the normal login may still be a
  /// view-only login (Login ID can be an email)
  static bool shouldTryAfter(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());

  /// 403 from the gateway for a change
  static bool isViewOnlyRefusal(String body) =>
      body.contains('VIEW_ONLY') || body.contains('view-only');

  static const String viewOnlyMessage =
      'This is a view-only login. Changes are not allowed.';
}
