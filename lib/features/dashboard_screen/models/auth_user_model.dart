// ============================================================
// AUTH USER  (the logged-in user: GET /user/user-details -> "User")
//
// Who can see what (same as the web dashboard):
//   isAdmin = true   -> ALL locations of the account
//   isAdmin = false  -> only assigned_location locations
//   role = "owner"   -> can also switch into all client accounts
// ============================================================

import 'package:eazotel/features/dashboard_screen/models/HotelIdProfileResponseModel%20.dart';

class AuthUserModel {
  const AuthUserModel({
    required this.role,
    required this.isAdmin,
    required this.assignedHids,
    this.gatewayAccess = const {},
    this.displayName = '',
    this.email = '',
    this.phone = '',
    this.accessScope = const {},
    this.locationScopes = const {},
  });

  /// owner / admin / user ...
  final String role;
  final bool isAdmin;

  /// Locations given to a team member (hotel ids)
  final List<String> assignedHids;

  /// hid -> accessScope.gatewayManager (only locations that have a scope)
  final Map<String, bool> gatewayAccess;
  final String displayName;
  final String email;
  final String phone;

  /// The user's own accessScope (only these areas can be given to others)
  final Map<String, dynamic> accessScope;

  /// hid -> accessScope of that location (team members)
  final Map<String, Map<String, dynamic>> locationScopes;

  bool get isOwner => role.toLowerCase() == 'owner';

  /// Payment Gateway menu item (same rule as web useSidebarItems):
  /// admin, or no scope saved for this location, or the scope allows it
  bool canUsePaymentGateway(String hid) =>
      isAdmin || (gatewayAccess[hid] ?? true);

  /// Web useSidebarItems canSeeItem: admin, or no scope saved for this
  /// location, or the area is on ("true" string or bool)
  bool can(String scopeKey, String hid) {
    if (isAdmin) return true;
    final scope = locationScopes[hid];
    if (scope == null) return true;
    final v = scope[scopeKey];
    return v == true || v == 'true';
  }

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    final assigned = json['assigned_location'];

    return AuthUserModel(
      role: '${json['role'] ?? ''}'.trim(),
      isAdmin: json['isAdmin'] == true,
      assignedHids: [
        if (assigned is List)
          for (final item in assigned)
            if (item is Map && '${item['hid'] ?? ''}'.trim().isNotEmpty)
              '${item['hid']}'.trim(),
      ],
      gatewayAccess: {
        if (assigned is List)
          for (final item in assigned)
            if (item is Map && item['accessScope'] is Map)
              '${item['hid']}'.trim():
                  item['accessScope']['gatewayManager'] == true,
      },
      displayName: '${json['displayName'] ?? json['userName'] ?? ''}'.trim(),
      email: '${json['emailId'] ?? ''}'.trim(),
      phone: '${json['phone'] ?? ''}'.trim(),
      accessScope: json['accessScope'] is Map
          ? Map<String, dynamic>.from(json['accessScope'])
          : const {},
      locationScopes: {
        if (assigned is List)
          for (final item in assigned)
            if (item is Map && item['accessScope'] is Map)
              '${item['hid']}'.trim(): Map<String, dynamic>.from(
                item['accessScope'],
              ),
      },
    );
  }

  /// Which locations this user can open
  List<HotelModel> allowedHotels(List<HotelModel> all) {
    if (isAdmin) return all;
    return all.where((h) => assignedHids.contains(h.hotelId)).toList();
  }

  /// Which location to open: the one from last time (if still allowed),
  /// otherwise admin -> last one, team member -> first one (same as web)
  HotelModel? pickHotel(List<HotelModel> allowed, String? savedHid) {
    if (allowed.isEmpty) return null;

    final saved = allowed.where((h) => h.hotelId == savedHid);
    if (saved.isNotEmpty) return saved.first;

    return isAdmin ? allowed.last : allowed.first;
  }
}

/// One client account for the owner (GET /admin/get-all-clients -> data[])
class ClientAccountModel {
  const ClientAccountModel({
    required this.hotelName,
    required this.hotelEmail,
    required this.ndid,
    required this.firstHotelId,
    required this.city,
    required this.state,
    required this.country,
  });

  final String hotelName;

  /// Switching uses this email
  final String hotelEmail;
  final String ndid;

  /// This location opens after switching
  final String firstHotelId;
  final String city;
  final String state;
  final String country;

  String get place =>
      [city, state, country].where((e) => e.trim().isNotEmpty).join(', ');

  factory ClientAccountModel.fromJson(Map<String, dynamic> json) {
    final hotels = json['hotels'];
    final first = hotels is Map && hotels.isNotEmpty
        ? hotels.entries.first
        : null;
    final hotel = first?.value is Map ? first!.value as Map : const {};

    String s(dynamic v) {
      final text = '${v ?? ''}'.trim();
      return text == 'null' ? '' : text;
    }

    return ClientAccountModel(
      hotelName: s(json['hotelName']).isNotEmpty
          ? s(json['hotelName'])
          : s(hotel['local']),
      hotelEmail: s(json['hotelEmail']),
      ndid: s(json['ndid']),
      firstHotelId: first == null ? '' : '${first.key}',
      city: s(hotel['city']),
      state: s(hotel['state']),
      country: s(hotel['country']),
    );
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      hotelName,
      city,
      state,
      country,
      hotelEmail,
    ].join(' ').toLowerCase().contains(q);
  }
}
