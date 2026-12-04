// ============================================================
// VIEW-ONLY LOGINS  (web: redux/api/viewersApi.js, utils/viewerRules.js)
// gian-new /api/v1/viewers. Field names from gian-new viewers.dto.ts.
// A viewer = {id, userId, loginId, name, enabled, access {hids, areas},
// createdAt, lastLoginAt}. In access, null = all (also added later).
// ============================================================

import 'dart:math';

/// gian-new: at most 10 view-only logins per client (and per "Add several")
const kMaxViewers = 10;
const kViewerPasswordMin = 8;
const kViewerLoginIdMax = 100;

String _str(dynamic v) => v == null ? '' : '$v'.trim();

DateTime? _date(dynamic v) {
  if (v is Map) v = v[r'$date'];
  return DateTime.tryParse(_str(v))?.toLocal();
}

List<String>? _ids(dynamic v) =>
    v is List ? [for (final x in v) _str(x)] : null;

// ============================================================
// ACCESS
// ============================================================

class ViewerAccess {
  const ViewerAccess({this.hids, this.areas});

  /// null = every property / every area
  final List<String>? hids;
  final List<String>? areas;

  static const all = ViewerAccess();

  bool get isAll => hids == null && areas == null;

  /// At least one property and one area (web isAccessComplete)
  bool get isComplete =>
      (hids == null || hids!.isNotEmpty) &&
      (areas == null || areas!.isNotEmpty);

  ViewerAccess copyWith({
    List<String>? Function()? hids,
    List<String>? Function()? areas,
  }) => ViewerAccess(
    hids: hids == null ? this.hids : hids(),
    areas: areas == null ? this.areas : areas(),
  );

  factory ViewerAccess.fromJson(dynamic json) => json is Map
      ? ViewerAccess(hids: _ids(json['hids']), areas: _ids(json['areas']))
      : all;

  Map<String, dynamic> toJson() => {'hids': hids, 'areas': areas};
}

class ViewerProperty {
  const ViewerProperty(this.hid, this.name);
  final String hid;
  final String name;
}

class ViewerArea {
  const ViewerArea(this.id, this.label);
  final String id;
  final String label;
}

// ============================================================
// ONE LOGIN
// ============================================================

class ViewerLogin {
  const ViewerLogin({
    required this.id,
    required this.userId,
    required this.loginId,
    required this.name,
    required this.enabled,
    required this.access,
    this.createdAt,
    this.lastLoginAt,
  });

  final String id;
  final String userId;
  final String loginId;
  final String name;
  final bool enabled;
  final ViewerAccess access;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  String get initials {
    final words = (name.isNotEmpty ? name : loginId)
        .split(RegExp(r'[\s._@-]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    final text = words.length > 1
        ? words.first[0] + words[1][0]
        : words.first.substring(0, min(2, words.first.length));
    return text.toUpperCase();
  }

  ViewerLogin copyWith({bool? enabled, ViewerAccess? access}) => ViewerLogin(
    id: id,
    userId: userId,
    loginId: loginId,
    name: name,
    enabled: enabled ?? this.enabled,
    access: access ?? this.access,
    createdAt: createdAt,
    lastLoginAt: lastLoginAt,
  );

  factory ViewerLogin.fromJson(Map<String, dynamic> json) => ViewerLogin(
    id: _str(json['id'] ?? json['_id']),
    userId: _str(json['userId']),
    loginId: _str(json['loginId']),
    name: _str(json['name']),
    enabled: json['enabled'] != false,
    access: ViewerAccess.fromJson(json['access']),
    createdAt: _date(json['createdAt']),
    lastLoginAt: _date(json['lastLoginAt']),
  );
}

/// GET /viewers -> {hotelName, properties, areas, viewers}
class ViewersPage {
  const ViewersPage({
    this.hotelName = '',
    this.properties = const [],
    this.areas = const [],
    this.viewers = const [],
  });

  final String hotelName;
  final List<ViewerProperty> properties;
  final List<ViewerArea> areas;
  final List<ViewerLogin> viewers;

  factory ViewersPage.fromJson(dynamic json) {
    if (json is! Map) return const ViewersPage();
    List<Map<String, dynamic>> list(String key) => [
      if (json[key] is List)
        for (final x in json[key] as List)
          if (x is Map) Map<String, dynamic>.from(x),
    ];
    return ViewersPage(
      hotelName: _str(json['hotelName']),
      properties: [
        for (final p in list('properties'))
          ViewerProperty(
            _str(p['hid']),
            _str(p['name']).isEmpty ? _str(p['hid']) : _str(p['name']),
          ),
      ],
      areas: [
        for (final a in list('areas'))
          ViewerArea(_str(a['id']), _str(a['label'])),
      ],
      viewers: [for (final v in list('viewers')) ViewerLogin.fromJson(v)],
    );
  }

  /// "All properties" / "Lake View, Hill Top" (web describeViewerAccess)
  String whereText(ViewerAccess a) {
    if (a.hids == null) return 'All properties';
    final names = {for (final p in properties) p.hid: p.name};
    return a.hids!.map((h) => names[h] ?? h).join(', ');
  }

  String whatText(ViewerAccess a) {
    if (a.areas == null) return 'All areas';
    final labels = {for (final x in areas) x.id: x.label};
    return a.areas!.map((id) => labels[id] ?? id).join(', ');
  }
}

/// Answer of make / new password: the password is only in this answer
/// (null when it was typed)
class ViewerCredentials {
  const ViewerCredentials({required this.viewer, this.password});
  final ViewerLogin viewer;
  final String? password;

  factory ViewerCredentials.fromJson(dynamic json) {
    final map = json is Map ? json : const {};
    final password = _str(map['password']);
    return ViewerCredentials(
      viewer: ViewerLogin.fromJson(
        map['viewer'] is Map ? Map<String, dynamic>.from(map['viewer']) : {},
      ),
      password: password.isEmpty ? null : password,
    );
  }
}

// ============================================================
// "MAKE SEVERAL" (POST /viewers/bulk)
// ============================================================

class ViewerRow {
  ViewerRow({this.loginId = '', this.name = '', this.password = ''});
  String loginId;
  String name;
  String password;

  bool get isBlank =>
      loginId.trim().isEmpty && name.trim().isEmpty && password.isEmpty;

  Map<String, dynamic> toJson() => {
    'loginId': loginId.trim().toLowerCase(),
    if (name.trim().isNotEmpty) 'name': name.trim(),
    if (password.isNotEmpty) 'password': password,
  };
}

class BulkViewersResult {
  const BulkViewersResult({
    required this.rejected,
    required this.problems,
    required this.created,
    required this.failed,
  });

  final bool rejected;

  /// row (from 0, in the order sent) -> message
  final Map<int, String> problems;
  final List<({int row, ViewerCredentials login})> created;
  final Map<int, String> failed;

  factory BulkViewersResult.fromJson(dynamic json) {
    final map = json is Map ? json : const {};
    Map<int, String> byRow(String key) {
      final out = <int, String>{};
      for (final p in map[key] is List ? map[key] as List : const []) {
        if (p is! Map) continue;
        final row = int.tryParse('${p['row']}') ?? -1;
        out[row] = [
          out[row],
          _str(p['message']),
        ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
      }
      return out;
    }

    return BulkViewersResult(
      rejected: map['rejected'] == true,
      problems: byRow('problems'),
      failed: byRow('failed'),
      created: [
        for (final c
            in map['created'] is List ? map['created'] as List : const [])
          if (c is Map)
            (
              row: int.tryParse('${c['row']}') ?? -1,
              login: ViewerCredentials.fromJson(c),
            ),
      ],
    );
  }
}

// ============================================================
// RULES (web utils/viewerRules.js, same as gian-new)
// ============================================================

final _shortId = RegExp(
  r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$',
  caseSensitive: false,
);
final _emailId = RegExp(
  r"^[a-z0-9_%+'-]+(?:\.[a-z0-9_%+'-]+)*@(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$",
  caseSensitive: false,
);

/// null when it can be a Login ID (email or name.hotel), else what is wrong
String? viewerLoginIdProblem(String value) {
  final text = value.trim();
  if (text.isEmpty) return 'Type a login ID';
  if (text.length < 5 || text.length > kViewerLoginIdMax) {
    return '5 to $kViewerLoginIdMax characters';
  }
  if (text.contains('@')) {
    return _emailId.hasMatch(text) ? null : 'Not a valid email address';
  }
  return _shortId.hasMatch(text)
      ? null
      : 'Use an email, or two words joined by a dot (spectra.hotel)';
}

/// The name gian-new gives a login made without one:
/// "ashoo.b@spectra.com" -> "Ashoo B", "spectra.hotel" -> "Spectra"
String viewerNameFor(String loginId) {
  final text = loginId.trim().toLowerCase();
  final head = text.contains('@')
      ? text.split('@').first
      : text.split('.').first;
  final name = head
      .split(RegExp(r"[._+%'-]+"))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
  final cut = name.length > 60 ? name.substring(0, 60).trim() : name;
  return cut.length >= 2 ? cut : text;
}

/// Pasted lines -> rows: one login per line, cells split by tab / comma /
/// semicolon; the cell that looks like a Login ID is the ID, then name,
/// then password. A line of only emails split by spaces = one row each.
List<ViewerRow> parseViewerRows(String text) {
  final header = RegExp(
    r'^(name|login ?id|e-?mail|password)$',
    caseSensitive: false,
  );
  final rows = <ViewerRow>[];
  for (final raw in text.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final words = line.split(RegExp(r'[\s,;]+')).where((w) => w.isNotEmpty);
    final cellsList = words.length > 1 && words.every((w) => w.contains('@'))
        ? [
            for (final w in words) [w],
          ]
        : [
            line
                .split(RegExp(r'\t|,|;'))
                .map((c) => c.trim())
                .where((c) => c.isNotEmpty)
                .toList(),
          ];
    for (final cells in cellsList) {
      if (cells.any(header.hasMatch)) continue;
      final at = cells.indexWhere(
        (c) => c.contains('@') || _shortId.hasMatch(c),
      );
      final rest = [
        for (var i = 0; i < cells.length; i++)
          if (i != at) cells[i],
      ];
      final row = ViewerRow(
        loginId: at >= 0 ? cells[at].toLowerCase() : '',
        name: rest.isNotEmpty ? rest[0] : '',
        password: rest.length > 1 ? rest[1] : '',
      );
      if (row.loginId.isNotEmpty || row.name.isNotEmpty) rows.add(row);
    }
  }
  return rows;
}

/// No 0/O, 1/l/I: passwords are read out over the phone
String makeViewerPassword() {
  const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
  final r = Random.secure();
  return List.generate(12, (_) => alphabet[r.nextInt(alphabet.length)]).join();
}

/// The text "Copy all details" puts on the clipboard
String viewerShareText(String loginId, String? password, String signInUrl) => [
  'View-only access to the Eazotel dashboard',
  'Sign in: $signInUrl',
  'Login ID: $loginId',
  if (password != null) 'Password: $password',
].join('\n');
