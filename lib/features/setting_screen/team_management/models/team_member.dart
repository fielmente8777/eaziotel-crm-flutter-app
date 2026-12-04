// ============================================================
// TEAM MEMBER  (web: pages/UserMgmt/teamUtils.js, userAccess.js)
// GET /user/<token> -> data[]. Read from the raw JSON so values like
// "true" (string) and keys the app does not know are kept on save.
// ============================================================

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// The API stores "on" as the string "true" or as a boolean
bool isGranted(dynamic v) => v == true || v == 'true';

// ============================================================
// ACCESS AREAS
// ============================================================

class TeamAccess {
  TeamAccess._();

  /// Areas offered in the form: label -> accessScope key (web accessRoles
  /// that have a key in accessScopeMap, in the same order)
  static const roles = <String, String>{
    'CMS': 'cms',
    'Social Media': 'social_media',
    'Front Desk': 'frontDesk',
    'Seo Manager': 'seoManager',
    'Booking Engine': 'bookingEngine',
    'Reservation Desk': 'booking_engine',
    'Enquiries Management': 'enquiriesManagement',
    'Eazobot': 'eazbot',
    'Email Marketing': 'emailmarketing',
    'SMS Marketing': 'smsmarketing',
    'User Management': 'usermanagement',
    'WhatsApp Marketing': 'whatsapp',
    'Payment Gateway': 'gatewayManager',
    'GRM': 'grm',
  };

  /// Every permission a new location starts with (all off)
  static const none = <String, dynamic>{
    'analyticsandreporting': false,
    'bookingEngine': false,
    'channelManager': false,
    'cms': false,
    'conversationaltool': false,
    'eazobot': false,
    'emailmarketing': false,
    'enquiriesManagement': false,
    'foodManager': false,
    'frontDesk': false,
    'gatewayManager': false,
    'guestRequestManagement': false,
    'humanResourceManagement': false,
    'leadgenform': false,
    'reservationDesk': false,
    'seoManager': false,
    'smsmarketing': false,
    'socialMedia': false,
    'themes': false,
    'usermanagement': false,
    'whatsappmarketing': false,
  };
}

// ============================================================
// ONE LOCATION OF A MEMBER
// ============================================================

class TeamLocation {
  TeamLocation({
    required this.hid,
    this.name = '',
    Map<String, dynamic>? accessScope,
    Map<String, dynamic>? raw,
  }) : accessScope = accessScope ?? Map.of(TeamAccess.none),
       raw = raw ?? const {};

  final String hid;

  /// disPlayLocation (the city)
  final String name;
  final Map<String, dynamic> accessScope;
  final Map<String, dynamic> raw;

  int get grantedCount => accessScope.values.where(isGranted).length;

  bool has(String key) => isGranted(accessScope[key]);

  TeamLocation withAccess(String key, dynamic value) => TeamLocation(
    hid: hid,
    name: name,
    accessScope: {...accessScope, key: value},
    raw: raw,
  );

  factory TeamLocation.fromJson(Map<String, dynamic> json) => TeamLocation(
    hid: '${json['hid'] ?? ''}'.trim(),
    name: '${json['disPlayLocation'] ?? ''}'.trim(),
    accessScope: json['accessScope'] is Map
        ? Map<String, dynamic>.from(json['accessScope'])
        : <String, dynamic>{},
    raw: json,
  );

  Map<String, dynamic> toJson() => {
    ...raw,
    'hid': hid,
    if (name.isNotEmpty) 'disPlayLocation': name,
    'accessScope': accessScope,
  };
}

// ============================================================
// MEMBER
// ============================================================

class TeamMember {
  const TeamMember({
    this.id = '',
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isAdmin,
    required this.locations,
    this.createdAt,
  });

  /// The user id the activity log is keyed by (nexon sends _id as {$oid})
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool isAdmin;
  final List<TeamLocation> locations;
  final DateTime? createdAt;

  /// The account holder: sign-up saves "superadmin", older accounts "owner"
  bool get isOwner => role == 'owner' || role == 'superadmin';

  /// View-only logins (role "viewer") are not team members: they are
  /// listed on their own (web usersApi)
  bool get isViewer => role == 'viewer';

  /// "Ravi Kumar" -> "RK"; falls back to the email
  String get initials {
    final text = (name.isNotEmpty ? name : email).trim();
    if (text.isEmpty) return '?';
    final parts = text.split(RegExp(r'\s+'));
    final letters = parts.length > 1
        ? parts.first.characters.first + parts.last.characters.first
        : text.characters.take(2).toString();
    return letters.toUpperCase();
  }

  String get addedLabel =>
      createdAt == null ? '—' : DateFormat('d MMM yyyy').format(createdAt!);

  bool worksAt(String hid) => locations.any((l) => l.hid == hid);

  /// How many areas the member can use at [hid]
  int accessCount(String hid) =>
      locations.where((l) => l.hid == hid).firstOrNull?.grantedCount ?? 0;

  bool matches(String search) {
    final term = search.trim().toLowerCase();
    if (term.isEmpty) return true;
    return [name, email, phone].any((v) => v.toLowerCase().contains(term));
  }

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    final list = json['assigned_location'];
    final rawId = json['_id'];
    return TeamMember(
      id: '${rawId is Map ? rawId[r'$oid'] ?? '' : rawId ?? ''}'.trim(),
      name: '${json['displayName'] ?? json['userName'] ?? ''}'.trim(),
      email: '${json['emailId'] ?? ''}'.trim(),
      phone: '${json['phone'] ?? ''}'.trim(),
      role: '${json['role'] ?? ''}'.trim().toLowerCase(),
      isAdmin: json['isAdmin'] == true,
      locations: [
        if (list is List)
          for (final item in list)
            if (item is Map)
              TeamLocation.fromJson(Map<String, dynamic>.from(item)),
      ],
      createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}')?.toLocal(),
    );
  }
}
