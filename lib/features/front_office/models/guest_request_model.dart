// ============================================================
// GUEST REQUESTS (GRM)
// POST https://hmsbackend-7pyp.onrender.com/api/getrequest  { ndid, hid }
//   -> { data: [request] }
//
// NOTE: real JSON not seen yet (the GRM server said "Service Suspended"
// on 2026-10-28). Fields below are the ones the web dashboard reads:
// {
//   "_id": "..", "requestId": "..",
//   "guestName": "rahul", "guestPhoneNumber": "919876543210",
//   "roomNumber": "101",
//   "requestedItems": [ { "_id": "..", "item": "Towel", "quantity": 2 } ],
//   "specialRequest": "Extra pillow",
//   "status": "Pending",            // Pending / In Progress / Completed / Cancelled
//   "createdAt": "2026-05-02T13:43:14.000Z"
// }
// ============================================================

class GuestRequestItem {
  final String item;
  final int quantity;

  const GuestRequestItem(this.item, this.quantity);
}

class GuestRequest {
  final String id;
  final String guestName;
  final String phone;
  final String roomNumber;
  final List<GuestRequestItem> items;
  final String specialRequest;
  final String status;
  final DateTime? createdAt;

  const GuestRequest({
    required this.id,
    this.guestName = '',
    this.phone = '',
    this.roomNumber = '',
    this.items = const [],
    this.specialRequest = '',
    this.status = '',
    this.createdAt,
  });

  factory GuestRequest.fromJson(Map<String, dynamic> json) {
    String str(dynamic value) => value?.toString().trim() ?? '';

    final items = json['requestedItems'];

    return GuestRequest(
      id: str(json['_id'] ?? json['requestId']),
      guestName: str(json['guestName']),
      phone: str(json['guestPhoneNumber']),
      roomNumber: str(json['roomNumber']),
      items: items is List
          ? items
                .whereType<Map>()
                .map(
                  (e) => GuestRequestItem(
                    str(e['item']),
                    e['quantity'] is num
                        ? (e['quantity'] as num).toInt()
                        : int.tryParse(str(e['quantity'])) ?? 0,
                  ),
                )
                .toList()
          : const [],
      specialRequest: str(json['specialRequest']),
      status: str(json['status']),
      createdAt: DateTime.tryParse(str(json['createdAt']))?.toLocal(),
    );
  }

  static List<GuestRequest> listFromJson(dynamic json) {
    final data = json is Map ? json['data'] : null;
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((e) => GuestRequest.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}

/// Request statuses the backend stores (tabs on the list)
const List<String> guestRequestStatuses = [
  'Pending',
  'In Progress',
  'Completed',
  'Cancelled',
];
