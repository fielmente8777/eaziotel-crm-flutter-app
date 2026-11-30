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

  // ---------- room ----------
  final rooms = <BookingRoomModel>[].obs;
  final roomType = ''.obs;
  final loadingRooms = false.obs;
  final roomsError = false.obs;

  final saving = false.obs;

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

    for (final field in [nameField, phoneField]) {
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

  num get subtotal =>
      room == null ? 0 : room!.priceValue * roomsCount.value * nights;
  int get cgst => (subtotal * gstRate).round();
  int get sgst => (subtotal * gstRate).round();
  num get total => subtotal + cgst + sgst;

  /// what is still missing, so a disabled button is never a mystery
  List<String> get missing {
    _typed.value; // listen to typing
    return [
      if (nameField.text.trim().isEmpty) 'guest name',
      if (phoneField.text.trim().isEmpty) 'phone number',
      if (nights <= 0) 'stay dates',
      if (roomType.value.isEmpty) 'room',
    ];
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
          'discount': 0,
          'ref_no': '',
          'payment_provider': 'Stripe',
          'mode': 'Credit Card',
          'status': 'Pending',
          'pay_id': '',
          'total': subtotal,
          'tax': cgst + sgst,
          'amountPay': total,
          'special_request': requestsField.text.trim(),
          'checked_in': false,
          'checked_out': false,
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
