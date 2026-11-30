// ============================================================
// CALENDAR RESPONSE (one week, per room type)
//
// Inventory:
//   GET  https://nexon.eazotel.com/inventory/getinventory/all/<token>/<hid>
//   POST https://nexon.eazotel.com/inventory/getinventory/all/nextprev/<token>/<hid>
// {
//   "Inventory": { "0": { "2026-10-23": 5, ... }, "9": { ... } },
//   "Status": true, "next": "2026-10-30", "prev": "2026-10-23"
// }
//
// Price:
//   GET  https://nexon.eazotel.com/price/getprice/all/<token>/<hid>
//   POST https://nexon.eazotel.com/price/getprice/all/nextprev/<token>
// {
//   "Prices": { "0": { "2026-10-23": "9876", ... }, "9": { ... } },
//   "Status": true, "next": "2026-10-30", "prev": "2026-10-23"
// }
// ============================================================

class BookingCalendarResponseModel {
  final bool? status; // Status

  /// { roomTypeId: { "YYYY-MM-DD": "value" } } (values kept as text)
  final Map<String, Map<String, String>>? values; // Inventory / Prices
  final String? next;
  final String? prev;

  BookingCalendarResponseModel({
    this.status,
    this.values,
    this.next,
    this.prev,
  });

  /// [key] is "Inventory" or "Prices"
  factory BookingCalendarResponseModel.fromJson(
    Map<String, dynamic> json, {
    required String key,
  }) {
    final raw = _toMap(json[key]) ?? const <String, dynamic>{};

    return BookingCalendarResponseModel(
      status: json['Status'] as bool?,
      values: {
        for (final room in raw.entries)
          room.key: {
            for (final day
                in (_toMap(room.value) ?? const <String, dynamic>{}).entries)
              day.key: day.value?.toString() ?? '',
          },
      },
      next: json['next']?.toString(),
      prev: json['prev']?.toString(),
    );
  }

  Map<String, dynamic> toJson({required String key}) => {
    'Status': status,
    key: values,
    'next': next,
    'prev': prev,
  };

  /// The week's dates, sorted ("YYYY-MM-DD")
  List<String> get dates {
    final first = values?.values.isNotEmpty == true
        ? values!.values.first.keys.toList()
        : <String>[];
    return first..sort();
  }

  /// Room type ids in this week
  List<String> get roomIds => values?.keys.toList() ?? <String>[];
}

// ============================================================
// SAFE HELPERS
// ============================================================

Map<String, dynamic>? _toMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}
