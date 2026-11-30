import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/fo_booking_model.dart';
import '../services/front_office_service.dart';

/// Reservation desk: every booking of the hotel, or the filtered ones.
class ReservationDeskController extends GetxController {
  final FrontOfficeService _service = FrontOfficeService();

  final LocationController locationController = Get.put(LocationController());

  // ============================================================
  // STATE
  // ============================================================

  final bookings = <FoBooking>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  /// null = all bookings
  final filter = Rxn<BookingFilter>();

  String _hotelId = '';

  @override
  void onInit() {
    super.onInit();

    _hotelId = locationController.selectedHotel.value?.hotelId ?? '';

    // Reload when the hotel changes
    ever(locationController.selectedHotel, (hotel) {
      _hotelId = hotel?.hotelId ?? '';
      loadBookings();
    });

    loadBookings();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> applyFilter(BookingFilter? value) async {
    filter.value = value;
    await loadBookings();
  }

  Future<void> loadBookings() async {
    final hid = _hotelId;

    if (hid.isEmpty) {
      bookings.clear();
      errorMessage.value = 'No hotel selected';
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _service.getBookings(hid: hid, filter: filter.value);

      if (hid != _hotelId) return;

      // newest first, like the web table (reverse of the API's order)
      bookings.assignAll(result.reversed);
    } catch (e) {
      debugPrint('BOOKINGS LOAD ERROR: $e');

      if (hid != _hotelId) return;

      bookings.clear();
      errorMessage.value = e is ApiException
          ? e.message
          : 'Unable to load bookings. Please try again.';
    } finally {
      if (hid == _hotelId) isLoading.value = false;
    }
  }
}
