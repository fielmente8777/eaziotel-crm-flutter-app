// ============================================================
// LEAD -> BOOKING CONTROLLER  (Lead Details "Create booking" sheet)
//
// Same logic as web ConvertToBookingDialog.jsx:
//   - form starts from the lead (name, phone, email, location, dates, guests)
//   - bill = room price x rooms x nights, CGST 6 % + SGST 6 %
//   - "Still needed" list explains a disabled Create button
// One controller per open sheet (tagged by lead id, deleted on close).
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/booking_engine/models/booking_rooms_response_model.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/services/lead_booking_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class LeadBookingController extends GetxController {
  final LeadModel lead;

  LeadBookingController(this.lead);

  final DashboardController dashboard = Get.find<DashboardController>();

  /// CGST and SGST, each on the room charge
  static const double gstRate = 0.06;

  // ---------- guest ----------
  final nameField = TextEditingController();
  final phoneField = TextEditingController();
  final emailField = TextEditingController();
  final addressField = TextEditingController();
  final requestsField = TextEditingController();

  /// bumps when a guest field changes, so the "still needed" list redraws
  final _typed = 0.obs;

  // ---------- stay ----------
  final checkIn = Rxn<DateTime>();
  final checkOut = Rxn<DateTime>();
  final guests = 1.obs;
  final roomsCount = 1.obs;

  // ---------- room (optional) ----------
  final rooms = <BookingRoomModel>[].obs;
  final roomType = ''.obs;
  final loadingRooms = false.obs;
  final roomsError = false.obs;

  // ---------- price & payment ----------
  /// price a night when a room is picked ('' = the room's own price)
  final rateField = TextEditingController();

  /// the total, typed when no room is picked (optional)
  final amountField = TextEditingController();
  final paymentStatus = 'PENDING'.obs;
  final paymentMode = ''.obs;

  final saving = false.obs;

  /// payment.Status values the Reservation desk / Front desk read
  static const paymentStatuses = [
    (label: 'Not paid yet', value: 'PENDING', color: Color(0xFFEF4444)),
    (label: 'Pay at hotel', value: 'PAY_AT_HOTEL', color: Color(0xFF94A3B8)),
    (label: 'Advance paid', value: 'ADVANCED', color: Color(0xFFF59E0B)),
    (label: 'Fully paid', value: 'SUCCESS', color: Color(0xFF10B981)),
  ];

  static const paymentModes = [
    (label: 'Not set', value: ''),
    (label: 'Cash', value: 'Cash'),
    (label: 'UPI', value: 'UPI'),
    (label: 'Card', value: 'Card'),
    (label: 'Bank transfer', value: 'Bank Transfer'),
    (label: 'Other', value: 'Other'),
  ];

  String get hid => dashboard.selectedHotelId.value;

  String get ndid {
    final fromLead = lead.ndid?.trim() ?? '';
    return fromLead.isNotEmpty
        ? fromLead
        : (dashboard.user.value?.profile.ndid ?? '');
  }

  @override
  void onInit() {
    super.onInit();

    // start from what the lead already told us
    nameField.text = lead.name?.trim() ?? '';
    phoneField.text = lead.contact?.trim() ?? '';
    emailField.text = lead.email?.trim() ?? '';
    addressField.text = lead.location?.trim() ?? '';
    checkIn.value = parseLeadDate(lead.checkIn);
    checkOut.value = parseLeadDate(lead.checkOut);
    if (checkIn.value != null &&
        checkOut.value != null &&
        !checkOut.value!.isAfter(checkIn.value!)) {
      checkOut.value = null;
    }
    final g = int.tryParse(lead.numberOfGuest?.trim() ?? '') ?? 1;
    guests.value = g < 1 ? 1 : g;

    for (final field in [nameField, phoneField, rateField, amountField]) {
      field.addListener(() => _typed.value++);
    }

    loadRooms();
  }

  @override
  void onClose() {
    for (final field in [
      nameField,
      phoneField,
      emailField,
      addressField,
      requestsField,
      rateField,
      amountField,
    ]) {
      field.dispose();
    }
    super.onClose();
  }

  // ============================================================
  // ROOMS
  // ============================================================
  Future<void> loadRooms() async {
    if (hid.isEmpty) return;
    loadingRooms.value = true;
    roomsError.value = false;
    try {
      rooms.assignAll(await LeadBookingService.getRooms(hid));
    } catch (e) {
      debugPrint('❌ BOOKING ROOMS ERROR: $e');
      roomsError.value = true;
    } finally {
      loadingRooms.value = false;
    }
  }

  BookingRoomModel? get room =>
      rooms.firstWhereOrNull((r) => r.roomType == roomType.value);

  // ============================================================
  // BILL
  // ============================================================
  int get nights {
    final a = checkIn.value, b = checkOut.value;
    if (a == null || b == null) return 0;
    final n = DateUtils.dateOnly(b).difference(DateUtils.dateOnly(a)).inDays;
    return n < 0 ? 0 : n;
  }

  /// "" -> null, "1,200.5" -> 1200.5, "abc" -> NaN
  static double? parseAmount(String text) {
    final clean = text.replaceAll(',', '').trim();
    if (clean.isEmpty) return null;
    return double.tryParse(clean) ?? double.nan;
  }

  num get listRate => room?.priceValue ?? 0;

  /// price a night actually used (the typed one, else the room's)
  double? get rate {
    _typed.value;
    if (rateField.text.trim().isEmpty) return listRate.toDouble();
    return parseAmount(rateField.text);
  }

  bool get rateInvalid {
    final r = rate;
    return room != null && (r == null || r.isNaN || r < 0);
  }

  bool get specialRate => room != null && !rateInvalid && rate != listRate;

  double? get amount {
    _typed.value;
    return parseAmount(amountField.text);
  }

  bool get amountInvalid {
    final a = amount;
    return room == null && a != null && (a.isNaN || a < 0);
  }

  int get units => roomsCount.value * nights;
  bool get hasRoomBill => room != null && nights > 0 && !rateInvalid;
  num get listCharges => listRate * units;
  num get subtotal => hasRoomBill ? rate! * units : 0;
  num get discount =>
      hasRoomBill ? (listCharges - subtotal).clamp(0, double.infinity) : 0;
  int get cgst => (subtotal * gstRate).round();
  int get sgst => (subtotal * gstRate).round();

  /// the price saved with the booking (web: room bill, typed total, or none)
  ({num principal, num? tax, num? total}) get price {
    if (hasRoomBill) {
      return (
        principal: subtotal,
        tax: cgst + sgst,
        total: subtotal + cgst + sgst,
      );
    }
    final a = amount;
    if (room == null && a != null && !amountInvalid) {
      return (principal: a, tax: 0, total: a);
    }
    return (principal: 0, tax: null, total: null);
  }

  /// what is still missing, so a disabled button is never a mystery
  /// (web: only the guest name and the stay dates are needed)
  List<String> get missing {
    _typed.value; // listen to typing
    return [
      if (nameField.text.trim().isEmpty) 'guest name',
      if (nights <= 0) 'stay dates',
      if (rateInvalid) 'a valid price a night',
      if (amountInvalid) 'a valid amount',
    ];
  }

  /// the same room again clears it (a room is optional); a new room starts
  /// at its own price
  void pickRoom(String type) {
    roomType.value = roomType.value == type ? '' : type;
    rateField.clear();
  }

  String get assignee => (lead.assignee ?? '').trim();

  String get myName {
    final u = dashboard.authUser.value;
    final email = (u?.email ?? '').trim().toLowerCase();
    final member = (dashboard.userNameResponse()?.data ?? []).firstWhereOrNull(
      (m) => (m.emailId ?? '').trim().toLowerCase() == email,
    );
    final name = (member?.displayName ?? '').trim();
    // not in the team list (often the owner): the login's own name
    return name.isNotEmpty ? name : (u?.displayName ?? '').trim();
  }

  void setStay(DateTimeRange range) {
    checkIn.value = range.start;
    // the same day twice is not a stay
    checkOut.value = DateUtils.isSameDay(range.start, range.end)
        ? null
        : range.end;
  }

  // ============================================================
  // CREATE  (same body as web)
  // ============================================================
  /// true when the booking was created
  Future<bool> create() async {
    if (missing.isNotEmpty || saving.value) return false;
    if (hid.isEmpty || ndid.isEmpty) {
      AppSnackbar.error(
        'Could not create the booking',
        message: 'Hotel not selected. Please try again.',
      );
      return false;
    }

    final day = DateFormat('yyyy-MM-dd');
    final p = price;
    final leadId = lead.id ?? lead.leadId ?? '';
    final guestId = (lead.guestId ?? '').trim();
    saving.value = true;

    String? error;
    try {
      error = await LeadBookingService.createReservation(
        ndid: ndid,
        hid: hid,
        body: {
          'guestName': nameField.text.trim(),
          'emailId': emailField.text.trim(),
          'phone': phoneField.text.trim(),
          'city': '',
          'address': addressField.text.trim(),
          'label': '',
          'value': '',
          'checkIn': day.format(checkIn.value!),
          'checkOut': day.format(checkOut.value!),
          'adults': guests.value,
          'room_type': roomType.value,
          'quantity': roomsCount.value,
          'package_id': '',
          'package_name': 'none',
          'package_price': 0,
          'package_type': '',
          'code': '',
          'promo_id': '',
          // how much under the room's own price it was sold for
          'discount': discount,
          'ref_no': '',
          'payment_provider': '',
          'mode': paymentMode.value,
          'status': paymentStatus.value,
          'pay_id': '',
          'principal': p.principal,
          'total': p.total,
          'tax': p.tax,
          'amountPay': p.total,
          'special_request': requestsField.text.trim(),
          'checked_in': false,
          'checked_out': false,
          // the team records the booking; gian sends the guest nothing
          'sendPaymentLink': false,
          // where it was made and by whom (gian takes the email from the login)
          'createdVia': 'lead',
          'createdByName': myName,
          if (leadId.isNotEmpty) 'leadId': leadId,
          if (guestId.isNotEmpty) 'guestId': guestId,
        },
      );
    } on ApiException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('❌ CREATE BOOKING ERROR: $e');
      error = 'Please check your internet and try again.';
    } finally {
      saving.value = false;
    }

    if (error == null) {
      AppSnackbar.success(
        'Booking created',
        message:
            '${nameField.text.trim()} · $nights '
            '${nights == 1 ? 'night' : 'nights'}',
      );
      return true;
    }

    AppSnackbar.error('Could not create the booking', message: error);
    return false;
  }
}

/// "2026-10-12", "2026-10-12T14:00:00Z", "12-10-2026" or "12/10/2026"
/// (how older leads store dates) -> date, else null
DateTime? parseLeadDate(String? text) {
  final value = text?.trim() ?? '';
  if (value.isEmpty) return null;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(value)) {
    return DateTime.tryParse(value.substring(0, 10));
  }
  final parts = value.split(RegExp(r'[-/]'));
  if (parts.length == 3 && parts[2].length == 4) {
    final d = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d != null && m != null && y != null) return DateTime(y, m, d);
  }
  return null;
}
