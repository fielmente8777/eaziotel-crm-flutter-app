// ============================================================
// CONTACTS RESPONSE (GET https://nexon.eazotel.com/contact)
//
// {
//   "Data": [ { ...contact... } ],
//   "Message": "Contacts retrieved successfully",
//   "Status": true
// }
// ============================================================

import 'package:intl/intl.dart';

class ContactsResponseModel {
  final bool? status; // Status
  final String? message; // Message
  final List<ContactModel>? data; // Data

  ContactsResponseModel({this.status, this.message, this.data});

  factory ContactsResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['Data'];

    return ContactsResponseModel(
      status: json['Status'] as bool?,
      message: json['Message']?.toString(),
      data: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) => ContactModel.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : <ContactModel>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Message': message,
    'Data': data?.map((c) => c.toJson()).toList(),
  };
}

// ============================================================
// CONTACT (one item of Data[])
//
// {
//   "_id": "6926d8d105d084813a7b774f",
//   "added_from": "webform",
//   "created_at": "Wed, 26 Nov 2025 10:39:13 GMT",
//   "email": "aishwarya@eazotel.com",
//   "guest_id": "fcdfdd59-4432-4609-9b80-d306ef36e113",
//   "hid": "41913874",
//   "name": "Aishwarya",
//   "ndid": "5617a084-5783-4bac-b299-bdb6e8e471bb",
//   "phone": "919810455205"
// }
// ============================================================

class ContactModel {
  final String? id; // _id
  final String? addedFrom; // added_from
  final String? createdAt; // created_at
  final String? email;
  final String? guestId; // guest_id
  final String? hid;
  final String? name;
  final String? ndid;
  final String? phone;

  ContactModel({
    this.id,
    this.addedFrom,
    this.createdAt,
    this.email,
    this.guestId,
    this.hid,
    this.name,
    this.ndid,
    this.phone,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    return ContactModel(
      id: _toId(json['_id']),
      addedFrom: json['added_from']?.toString(),
      createdAt: json['created_at']?.toString(),
      email: json['email']?.toString(),
      guestId: json['guest_id']?.toString(),
      hid: json['hid']?.toString(),
      name: json['name']?.toString(),
      ndid: json['ndid']?.toString(),
      phone: json['phone']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    '_id': id,
    'added_from': addedFrom,
    'created_at': createdAt,
    'email': email,
    'guest_id': guestId,
    'hid': hid,
    'name': name,
    'ndid': ndid,
    'phone': phone,
  };

  // ============================================================
  // READY-TO-SHOW VALUES (for the screen)
  // ============================================================

  // Worked out once and cached (not on every frame while scrolling)

  /// null / "undefined" / "null" -> ''
  late final String nameText = _clean(name);
  late final String emailText = _clean(email);
  late final String phoneText = _clean(phone);

  /// "webform" -> "Webform"
  late final String sourceText = sourceLabel(_clean(addedFrom));

  /// "Wed, 26 Nov 2025 10:39:13 GMT" -> DateTime (phone's time zone)
  late final DateTime? createdDate = _toDate(createdAt);

  /// "26 Nov 2025, 04:09 PM" ('-' if no date)
  late final String createdLabel = createdDate == null
      ? '-'
      : _labelDate.format(createdDate!);

  /// Search box: name, phone or email
  bool matches(String term) => [
    nameText,
    phoneText,
    emailText,
  ].any((v) => v.toLowerCase().contains(term));

  // ============================================================
  // SOURCES (added_from)
  // ============================================================

  /// Server value -> label (web list + values seen in the API)
  static const Map<String, String> sources = {
    'webform': 'Webform',
    'web-form': 'Webform',
    'whatsapp': 'WhatsApp',
    'google_ads': 'Google Ads',
    'meta': 'Meta Leads',
    'website': 'Website',
    'Eazobot': 'Eazbot',
    'eazbot': 'Eazbot',
    'landing-page': 'Landing Page',
    'Call': 'Call',
  };

  /// Choices in the add / edit form (one per source)
  static const Map<String, String> formSources = {
    'webform': 'Webform',
    'whatsapp': 'WhatsApp',
    'google_ads': 'Google Ads',
    'meta': 'Meta Leads',
    'website': 'Website',
    'Eazobot': 'Eazbot',
    'landing-page': 'Landing Page',
    'Call': 'Call',
  };

  static String sourceLabel(String value) {
    if (value.isEmpty) return '-';
    return sources[value] ??
        sources[value.toLowerCase()] ??
        value.replaceAll(RegExp('[_-]'), ' ');
  }
}

// ============================================================
// SAFE HELPERS
// ============================================================

/// "_id" may come as a string or as {"$oid": "..."}
String? _toId(dynamic value) {
  if (value is Map) return value[r'$oid']?.toString();
  return value?.toString();
}

/// null / "undefined" / "null" -> ''
String _clean(String? value) {
  final text = value?.trim() ?? '';
  return text == 'undefined' || text == 'null' ? '' : text;
}

final DateFormat _httpDate = DateFormat('EEE, dd MMM yyyy HH:mm:ss', 'en_US');

/// Shown on the card (made once, reused for every contact)
final DateFormat _labelDate = DateFormat('d MMM yyyy, hh:mm a');

/// "Wed, 26 Nov 2025 10:39:13 GMT" or an ISO date -> local DateTime
DateTime? _toDate(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;

  final iso = DateTime.tryParse(text);
  if (iso != null) return iso.toLocal();

  try {
    return _httpDate
        .parseUtc(text.replaceFirst(RegExp(r'\s*GMT$'), ''))
        .toLocal();
  } catch (_) {
    return null;
  }
}
