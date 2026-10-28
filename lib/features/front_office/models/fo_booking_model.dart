// ============================================================
// BOOKINGS (Reservation desk / Front desk)
//
// GET  /booking/bookings/<token>/<hid>      -> { Status, Details: [booking] }
// POST /booking/filter/dates | /bookingid   -> { Status, Details: [booking] }
// POST /booking/filter/payment/<1|2|3>       -> { Status, Bookings: [booking] }
//
// One booking (real response, values can be null / "" on old bookings):
// {
//   "_id": { "$oid": "68b58cb6efd33f4c8e833594" },
//   "bookingId": "B2025090100012",
//   "bookingDate": { "$date": "2025-09-01T12:08:22.090Z" },   // or a string
//   "checkIn": "2025-09-05T14:00:00Z",   // or "2025-09-02" or ""
//   "checkOut": "2025-09-10T11:00:00Z",
//   "Adults": 2, "Kids": 1,               // number or string
//   "Bookings": [ { "Qty": 1, "RoomType": "Deluxe Suite" } ],
//   "roomNumbers": [ "401", "402" ],      // or [] / null
//   "guestInfo": { "guestName": "John", "EmailId": "..", "Phone": "+1-555..",
//                  "City": "New York", "Country": { "label": "United States",
//                  "value": "US" }, "address": ".." },
//   "price": { "Principal": 500, "Tax": 99.99, "Total": 599.99, "amountPay": 599.99 },
//   "payment": { "Mode": "Credit Card", "PayId": "..", "PaymentProvider": "Stripe",
//                "RefNo": "..", "Status": "Pending" },   // Paid / SUCCESS / REFUND ...
//   "packages": { "packageName": "Honeymoon Package", "packagePrice": 199.99,
//                 "specialRequest": "Airport pickup" },
//   "mealPlan": { "PackageName": "..", "PackagePrice": 199.99, "packageType": "Meal Plan" },
//   "Promocode": { "Code": "SUMMER25", "Discount": 25 },
//   "checked_in": false, "checked_out": false,    // old bookings
//   "isCheckedIn": true, "isCheckedOut": false     // new bookings
// }
// ============================================================

class FoBookingsResponse {
  final List<FoBooking> bookings;

  const FoBookingsResponse(this.bookings);

  factory FoBookingsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['Details'] ?? json['Bookings'];

    // a single booking can come as an object instead of a list
    final list = raw is List ? raw : (raw is Map ? [raw] : const []);

    return FoBookingsResponse(
      list
          .whereType<Map>()
          .map((e) => FoBooking.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class FoBookedRoom {
  final String roomType;
  final int qty;

  const FoBookedRoom(this.roomType, this.qty);
}

class FoBooking {
  final String bookingId;
  final DateTime? bookingDate;

  /// As the API sent them (shown in details)
  final String checkInText;
  final String checkOutText;

  /// Day of check-in / check-out (no time), null if missing
  final DateTime? checkIn;
  final DateTime? checkOut;

  final int adults;
  final int kids;
  final List<FoBookedRoom> rooms;
  final List<String> roomNumbers;

  final String guestName;
  final String email;
  final String phone;
  final String city;
  final String country;
  final String address;

  final num? principal;
  final num? tax;
  final num? total;
  final num? amountPay;

  final String paymentStatus;
  final String paymentMode;
  final String paymentProvider;
  final String payId;
  final String refNo;

  final String packageName;
  final String specialRequest;
  final String mealPlan;
  final String promoCode;

  final bool isCheckedIn;
  final bool isCheckedOut;

  const FoBooking({
    required this.bookingId,
    this.bookingDate,
    this.checkInText = '',
    this.checkOutText = '',
    this.checkIn,
    this.checkOut,
    this.adults = 0,
    this.kids = 0,
    this.rooms = const [],
    this.roomNumbers = const [],
    this.guestName = '',
    this.email = '',
    this.phone = '',
    this.city = '',
    this.country = '',
    this.address = '',
    this.principal,
    this.tax,
    this.total,
    this.amountPay,
    this.paymentStatus = '',
    this.paymentMode = '',
    this.paymentProvider = '',
    this.payId = '',
    this.refNo = '',
    this.packageName = '',
    this.specialRequest = '',
    this.mealPlan = '',
    this.promoCode = '',
    this.isCheckedIn = false,
    this.isCheckedOut = false,
  });

  factory FoBooking.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> map(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : const {};

    String str(dynamic value) {
      final text = value?.toString().trim() ?? '';
      return text == 'null' || text == 'None' ? '' : text;
    }

    final guest = map(json['guestInfo']);
    final price = map(json['price']);
    final payment = map(json['payment']);
    final packages = map(json['packages']);
    final meal = map(json['mealPlan']);
    final promo = map(json['Promocode'] ?? json['promocode']);

    final booked = json['Bookings'];
    final numbers = json['roomNumbers'];

    return FoBooking(
      bookingId: str(json['bookingId']),
      bookingDate: _parseTime(json['bookingDate']),
      checkInText: str(json['checkIn']),
      checkOutText: str(json['checkOut']),
      checkIn: _parseDay(json['checkIn']),
      checkOut: _parseDay(json['checkOut']),
      adults: _toInt(json['Adults']),
      kids: _toInt(json['Kids']),
      rooms: booked is List
          ? booked
                .whereType<Map>()
                .map((r) => FoBookedRoom(str(r['RoomType']), _toInt(r['Qty'])))
                .where((r) => r.roomType.isNotEmpty)
                .toList()
          : const [],
      roomNumbers: numbers is List
          ? numbers.map(str).where((n) => n.isNotEmpty).toList()
          : const [],
      guestName: str(guest['guestName']),
      email: str(guest['EmailId']),
      phone: str(guest['Phone']),
      city: str(guest['City']),
      country: str(map(guest['Country'])['label']),
      address: str(guest['address']),
      principal: _toNum(price['Principal']),
      tax: _toNum(price['Tax']),
      total: _toNum(price['Total']),
      amountPay: _toNum(price['amountPay']),
      paymentStatus: str(payment['Status']),
      paymentMode: str(payment['Mode']),
      paymentProvider: str(payment['PaymentProvider']),
      payId: str(payment['PayId']),
      refNo: str(payment['RefNo']),
      packageName: str(packages['packageName']),
      specialRequest: str(packages['specialRequest']),
      mealPlan: str(meal['PackageName']),
      promoCode: str(promo['Code']),
      // older bookings use checked_in / checked_out
      isCheckedIn: (json['isCheckedIn'] ?? json['checked_in']) == true,
      isCheckedOut: (json['isCheckedOut'] ?? json['checked_out']) == true,
    );
  }

  // ============================================================
  // DISPLAY HELPERS
  // ============================================================

  /// Payment status in capitals ("Paid" -> "PAID")
  String get paymentKey => paymentStatus.toUpperCase();

  bool get isCancelled => paymentKey == 'CANCELLED';

  String get roomsLabel => rooms
      .map((r) => r.qty > 1 ? '${r.roomType} × ${r.qty}' : r.roomType)
      .join(', ');

  // ============================================================
  // PARSE HELPERS
  // ============================================================

  /// { "$date": ".." } or a plain string
  static DateTime? _parseTime(dynamic value) {
    final raw = value is Map ? value[r'$date'] : value;
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return null;

    return DateTime.tryParse(text)?.toLocal();
  }

  /// "2025-09-02" or "2025-09-05T14:00:00Z" -> that day (local, no time)
  static DateTime? _parseDay(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;

    final parsed = DateTime.tryParse(text);
    if (parsed == null) return null;

    final local = text.length > 10 ? parsed.toLocal() : parsed;
    return DateTime(local.year, local.month, local.day);
  }

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

  static num? _toNum(dynamic value) =>
      value is num ? value : num.tryParse(value?.toString() ?? '');
}
