// ============================================================
// SEND NOTIFICATION (owner only) - models
// Shapes from gian services/fcm/fcm.broadcast.service.ts
// ============================================================

String _str(dynamic v) => v == null ? '' : '$v'.trim();

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

DateTime? _date(dynamic v) {
  if (v is Map) v = v[r'$date'];
  return v == null ? null : DateTime.tryParse('$v')?.toLocal();
}

/// Everyone or chosen people
enum PushAudience { all, users }

/// A person who has the app on at least one phone
class AudienceUser {
  const AudienceUser({
    required this.email,
    this.name = '',
    this.ndid = '',
    this.hotelName = '',
    this.devices = 0,
    this.platforms = const [],
    this.appVersion = '',
    this.lastSeenAt,
  });

  final String email;
  final String name;
  final String ndid;
  final String hotelName;
  final int devices;
  final List<String> platforms;
  final String appVersion;
  final DateTime? lastSeenAt;

  String get label => name.isNotEmpty ? name : email;

  bool matches(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return true;
    return email.toLowerCase().contains(s) ||
        name.toLowerCase().contains(s) ||
        hotelName.toLowerCase().contains(s);
  }

  factory AudienceUser.fromJson(Map<String, dynamic> json) => AudienceUser(
    email: _str(json['email']).toLowerCase(),
    name: _str(json['name']),
    ndid: _str(json['ndid']),
    hotelName: _str(json['hotelName']),
    devices: _int(json['devices']),
    platforms: json['platforms'] is List
        ? [for (final p in json['platforms'] as List) _str(p)]
        : const [],
    appVersion: _str(json['appVersion']),
    lastSeenAt: _date(json['lastSeenAt']),
  );
}

class PushAudienceData {
  const PushAudienceData({this.users = const [], this.devices = 0});

  final List<AudienceUser> users;

  /// phones saved for logged-in users
  final int devices;

  factory PushAudienceData.fromJson(Map<String, dynamic> json) =>
      PushAudienceData(
        users: json['users'] is List
            ? [
                for (final u in (json['users'] as List).whereType<Map>())
                  AudienceUser.fromJson(Map<String, dynamic>.from(u)),
              ].where((u) => u.email.isNotEmpty).toList()
            : const [],
        devices: _int(json['devices']),
      );
}

/// A notification that went out
class PushBroadcast {
  const PushBroadcast({
    required this.id,
    required this.title,
    this.body = '',
    this.imageUrl = '',
    this.url = '',
    this.audience = PushAudience.all,
    this.emails = const [],
    this.devices = 0,
    this.sent = 0,
    this.failed = 0,
    this.sentByEmail = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String imageUrl;
  final String url;
  final PushAudience audience;
  final List<String> emails;
  final int devices;
  final int sent;
  final int failed;
  final String sentByEmail;
  final DateTime? createdAt;

  bool get toEveryone => audience == PushAudience.all;

  factory PushBroadcast.fromJson(Map<String, dynamic> json) {
    final id = json['_id'];
    return PushBroadcast(
      id: id is Map ? _str(id[r'$oid']) : _str(id),
      title: _str(json['title']),
      body: _str(json['body']),
      imageUrl: _str(json['imageUrl']),
      url: _str(json['url']),
      audience: _str(json['audience']) == 'users'
          ? PushAudience.users
          : PushAudience.all,
      emails: json['emails'] is List
          ? [for (final e in json['emails'] as List) _str(e)]
          : const [],
      devices: _int(json['devices']),
      sent: _int(json['sent']),
      failed: _int(json['failed']),
      sentByEmail: _str(json['sentByEmail']),
      createdAt: _date(json['createdAt']),
    );
  }
}
