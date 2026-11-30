// ============================================================
// ROOMS RESPONSE (GET https://nexon.eazotel.com/room/<token>/<hid>)
//
// {
//   "Status": true,
//   "data": [ { ...room... } ]
// }
// ============================================================

import 'booking_constants.dart';

class BookingRoomsResponseModel {
  final bool? status; // Status
  final List<BookingRoomModel>? data;

  BookingRoomsResponseModel({this.status, this.data});

  factory BookingRoomsResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];

    return BookingRoomsResponseModel(
      status: json['Status'] as bool?,
      data: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) => BookingRoomModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : <BookingRoomModel>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'data': data?.map((r) => r.toJson()).toList(),
  };
}

// ============================================================
// ROOM (one item of data[])
//
// {
//   "_id": { "$oid": "69bc10fc5da2cbfdb1c63dbc" },
//   "adult": "2", "child": "2",
//   "changedPrice": { "weekday": "9876", "weekend": "9876" },
//   "hId": "41913874",
//   "inMaintanance": [ { "Message": "Event", "start": "2026-05-04",
//                        "end": "2026-05-06", "roomNumber": "2" } ],
//   "inventoryStatus": { "2026-05-04": 3 },
//   "isWeekendFormat": false,
//   "ndid": "...",
//   "noOfRooms": "5", "price": "9876",
//   "roomDescription": "...",
//   "roomFacilities": { "wifi": false, ... }   // old rooms: Map of bools
//                     [ "Wi-Fi", "Heater" ]      // new rooms: List of names
//   "roomImage": [ "https://..." ],
//   "roomName": "Deluxe", "roomNumbers": [ "1", "2" ],
//   "roomSubheading": "Best room", "roomTag": "",
//   "roomType": "0", "roomTypeName": null
// }
// ============================================================

class BookingRoomModel {
  final String? id; // _id.$oid
  final String? adult;
  final String? child;
  final RoomChangedPriceModel? changedPrice;
  final String? hId;
  final List<RoomMaintenanceModel>? inMaintenance; // inMaintanance
  final Map<String, int>? inventoryStatus;
  final bool? isWeekendFormat;
  final String? ndid;
  final String? noOfRooms;
  final String? price;
  final String? roomDescription;

  /// Facility names that are on (from a Map of bools or a List of names)
  final List<String>? roomFacilities;
  final List<String>? roomImage;
  final String? roomName;
  final List<String>? roomNumbers;
  final String? roomSubheading;
  final String? roomTag;
  final String? roomType; // room type id
  final String? roomTypeName;

  BookingRoomModel({
    this.id,
    this.adult,
    this.child,
    this.changedPrice,
    this.hId,
    this.inMaintenance,
    this.inventoryStatus,
    this.isWeekendFormat,
    this.ndid,
    this.noOfRooms,
    this.price,
    this.roomDescription,
    this.roomFacilities,
    this.roomImage,
    this.roomName,
    this.roomNumbers,
    this.roomSubheading,
    this.roomTag,
    this.roomType,
    this.roomTypeName,
  });

  factory BookingRoomModel.fromJson(Map<String, dynamic> json) {
    final maintenance = json['inMaintanance'];
    final inventory = _toMap(json['inventoryStatus']);

    return BookingRoomModel(
      id: _toId(json['_id']),
      adult: json['adult']?.toString(),
      child: json['child']?.toString(),
      changedPrice: _toMap(json['changedPrice']) != null
          ? RoomChangedPriceModel.fromJson(_toMap(json['changedPrice'])!)
          : null,
      hId: json['hId']?.toString(),
      inMaintenance: maintenance is List
          ? maintenance
                .whereType<Map>()
                .map(
                  (m) => RoomMaintenanceModel.fromJson(
                    Map<String, dynamic>.from(m),
                  ),
                )
                .toList()
          : <RoomMaintenanceModel>[],
      inventoryStatus: inventory?.map(
        (date, value) => MapEntry(date, _toInt(value) ?? 0),
      ),
      isWeekendFormat:
          json['isWeekendFormat'] == true || json['isWeekendFormat'] == 'true',
      ndid: json['ndid']?.toString(),
      noOfRooms: json['noOfRooms']?.toString(),
      price: json['price']?.toString(),
      roomDescription: json['roomDescription']?.toString(),
      roomFacilities: _toFacilities(json['roomFacilities']),
      // only real links (failed uploads were once saved as "No Image")
      roomImage: _toStringList(
        json['roomImage'],
      ).where((url) => url.startsWith('http')).toList(),
      roomName: json['roomName']?.toString(),
      roomNumbers: _toStringList(json['roomNumbers']),
      roomSubheading: json['roomSubheading']?.toString(),
      roomTag: json['roomTag']?.toString(),
      roomType: json['roomType']?.toString(),
      roomTypeName: json['roomTypeName']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    '_id': id,
    'adult': adult,
    'child': child,
    'changedPrice': changedPrice?.toJson(),
    'hId': hId,
    'inMaintanance': inMaintenance?.map((m) => m.toJson()).toList(),
    'inventoryStatus': inventoryStatus,
    'isWeekendFormat': isWeekendFormat,
    'ndid': ndid,
    'noOfRooms': noOfRooms,
    'price': price,
    'roomDescription': roomDescription,
    'roomFacilities': roomFacilities,
    'roomImage': roomImage,
    'roomName': roomName,
    'roomNumbers': roomNumbers,
    'roomSubheading': roomSubheading,
    'roomTag': roomTag,
    'roomType': roomType,
    'roomTypeName': roomTypeName,
  };

  // ============================================================
  // READY-TO-SHOW VALUES
  // ============================================================

  /// "Supreme Retreat" (server name, else from the room type id)
  String get typeLabel {
    final name = roomTypeName?.trim() ?? '';
    return name.isNotEmpty && name != 'null'
        ? name
        : BookingConstants.roomTypeName(roomType ?? '');
  }

  num get priceValue => num.tryParse(price ?? '') ?? 0;

  int get roomsCount => int.tryParse(noOfRooms ?? '') ?? 0;
}

// ============================================================
// CHANGED PRICE  { "weekday": "9876", "weekend": "9876" }
// ============================================================

class RoomChangedPriceModel {
  final String? weekday;
  final String? weekend;

  RoomChangedPriceModel({this.weekday, this.weekend});

  factory RoomChangedPriceModel.fromJson(Map<String, dynamic> json) {
    return RoomChangedPriceModel(
      weekday: json['weekday']?.toString(),
      weekend: json['weekend']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {'weekday': weekday, 'weekend': weekend};
}

// ============================================================
// MAINTENANCE / BLOCKED DATES (inMaintanance[])
// { "Message": "Event", "start": "2026-05-04", "end": "2026-05-06",
//   "roomNumber": "2" }
// ============================================================

class RoomMaintenanceModel {
  final String? message; // Message
  final String? start;
  final String? end;
  final String? roomNumber;

  RoomMaintenanceModel({this.message, this.start, this.end, this.roomNumber});

  factory RoomMaintenanceModel.fromJson(Map<String, dynamic> json) {
    return RoomMaintenanceModel(
      message: json['Message']?.toString(),
      start: json['start']?.toString(),
      end: json['end']?.toString(),
      roomNumber: json['roomNumber']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'Message': message,
    'start': start,
    'end': end,
    'roomNumber': roomNumber,
  };
}

// ============================================================
// SAFE HELPERS
// ============================================================

Map<String, dynamic>? _toMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

/// "_id" may be a string or { "$oid": "..." }
String? _toId(dynamic value) {
  if (value is Map) return value[r'$oid']?.toString();
  return value?.toString();
}

List<String> _toStringList(dynamic value) {
  if (value is! List) return <String>[];
  return value
      .where((e) => e != null)
      .map((e) => e.toString())
      .where((e) => e.isNotEmpty)
      .toList();
}

/// Old rooms: { "wifi": true, ... } -> keys that are true.
/// New rooms: [ "Wi-Fi", ... ].
List<String> _toFacilities(dynamic value) {
  if (value is Map) {
    return value.entries
        .where((e) => e.value == true || e.value == 'true')
        .map((e) => e.key.toString())
        .toList();
  }
  return _toStringList(value);
}
