// ============================================================
// TEAM - gian-new APIs  (web: redux/api/viewersApi.js, teamApi.js)
// Base BaseUrl.gianNew, the app's own (nexon) token as Bearer.
// Answers {success, data}; errors {success:false, responseMessage, code}.
//   viewers          GET/POST /api/v1/viewers, POST /bulk, GET /suggest
//   one viewer       PATCH/DELETE /api/v1/viewers/{id}, POST /{id}/reset-password
//   activity         GET /api/v1/team/activity?limit&before&member
//   welcome email    POST /api/v1/team/welcome-email {email, resend}
// ============================================================

import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';

import '../models/team_activity.dart';
import '../models/team_viewer.dart';

class TeamGianNewService {
  TeamGianNewService._();

  static const _base = BaseUrl.gianNew;

  static dynamic _data(String body) {
    final json = jsonDecode(body);
    return json is Map && json.containsKey('data') ? json['data'] : json;
  }

  // ============================================================
  // VIEW-ONLY LOGINS
  // ============================================================

  static Future<ViewersPage> getViewers() async {
    final r = await ApiClient.get(TeamApiEndpoint.viewers, baseUrl: _base);
    return ViewersPage.fromJson(_data(r.body));
  }

  /// A free Login ID for a name, e.g. spectra.northwellness
  static Future<String> suggestLoginId(String name) async {
    final r = await ApiClient.get(
      '${TeamApiEndpoint.viewerSuggest}?name=${Uri.encodeQueryComponent(name)}',
      baseUrl: _base,
    );
    final data = _data(r.body);
    return data is Map ? '${data['loginId'] ?? ''}' : '';
  }

  static Future<ViewerCredentials> createViewer({
    String? name,
    String? loginId,
    String? password,
    ViewerAccess? access,
  }) async {
    final r = await ApiClient.post(
      TeamApiEndpoint.viewers,
      baseUrl: _base,
      sensitive: true,
      body: {
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (loginId != null && loginId.trim().isNotEmpty)
          'loginId': loginId.trim().toLowerCase(),
        if (password != null && password.isNotEmpty) 'password': password,
        if (access != null && !access.isAll) 'access': access.toJson(),
      },
    );
    return ViewerCredentials.fromJson(_data(r.body));
  }

  /// Every row is checked first; with any problem nothing is made
  static Future<BulkViewersResult> addViewers({
    required List<ViewerRow> rows,
    ViewerAccess? access,
    bool checkOnly = false,
  }) async {
    final r = await ApiClient.post(
      TeamApiEndpoint.viewersBulk,
      baseUrl: _base,
      sensitive: true,
      body: {
        'viewers': [for (final row in rows) row.toJson()],
        if (access != null && !access.isAll) 'access': access.toJson(),
        'checkOnly': checkOnly,
      },
    );
    return BulkViewersResult.fromJson(_data(r.body));
  }

  /// Switch on / off, or change what it sees (signs it out)
  static Future<void> updateViewer(
    String id, {
    bool? enabled,
    ViewerAccess? access,
  }) async {
    await ApiClient.patch(
      TeamApiEndpoint.viewer(id),
      baseUrl: _base,
      body: {
        'enabled': ?enabled,
        if (access != null) 'access': access.toJson(),
      },
    );
  }

  /// password null = the server makes one (in this answer only)
  static Future<ViewerCredentials> resetPassword(
    String id, {
    String? password,
  }) async {
    final r = await ApiClient.post(
      TeamApiEndpoint.viewerResetPassword(id),
      baseUrl: _base,
      sensitive: true,
      body: {if (password != null && password.isNotEmpty) 'password': password},
    );
    return ViewerCredentials.fromJson(_data(r.body));
  }

  static Future<void> removeViewer(String id) =>
      ApiClient.delete(TeamApiEndpoint.viewer(id), baseUrl: _base);

  // ============================================================
  // ACTIVITY
  // ============================================================

  static Future<TeamActivityPage> getActivity({
    String? before,
    String? member,
    int limit = 50,
  }) async {
    final query = {
      'limit': '$limit',
      if (before != null && before.isNotEmpty) 'before': before,
      if (member != null && member.isNotEmpty) 'member': member,
    };
    final r = await ApiClient.get(
      '${TeamApiEndpoint.activity}?${Uri(queryParameters: query).query}',
      baseUrl: _base,
    );
    return TeamActivityPage.fromJson(_data(r.body));
  }

  // ============================================================
  // WELCOME EMAIL (sign-in link + login email, never the password)
  // ============================================================

  /// queued | already_queued | already_sent | cooldown | busy
  static Future<String> requestWelcomeEmail(String email) async {
    final r = await ApiClient.post(
      TeamApiEndpoint.welcomeEmail,
      baseUrl: _base,
      body: {'email': email, 'resend': false},
    );
    final data = _data(r.body);
    return data is Map ? '${data['outcome'] ?? ''}' : '';
  }
}
