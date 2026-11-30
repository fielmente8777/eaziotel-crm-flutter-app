import 'dart:async';

import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/guest_request_model.dart';
import '../services/front_office_service.dart';

/// Guest requests raised from the GRM site. Reloads every minute
/// while the screen is open (like the web page).
class GuestRequestsController extends GetxController {
  static const Duration _refreshEvery = Duration(seconds: 60);

  final FrontOfficeService _service = FrontOfficeService();

  final LocationController locationController = Get.put(LocationController());

  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  // ============================================================
  // STATE
  // ============================================================

  /// Newest first
  final requests = <GuestRequest>[].obs;
  final isLoading = true.obs;
  final isRefreshing = false.obs;
  final errorMessage = RxnString();

  /// '' = all statuses
  final status = ''.obs;
  final search = ''.obs;

  String _hotelId = '';
  Timer? _timer;

  String get ndid => dashboard.user.value?.profile.ndid ?? '';

  @override
  void onInit() {
    super.onInit();

    _hotelId = locationController.selectedHotel.value?.hotelId ?? '';

    ever(locationController.selectedHotel, (hotel) {
      _hotelId = hotel?.hotelId ?? '';
      requests.clear();
      load();
    });

    load();
    _timer = Timer.periodic(_refreshEvery, (_) => load(quiet: true));
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  // ============================================================
  // LIST + FILTER
  // ============================================================

  int countOf(String value) => value.isEmpty
      ? requests.length
      : requests.where((r) => r.status == value).length;

  List<GuestRequest> get visible {
    final term = search.value.trim().toLowerCase();

    return requests.where((r) {
      if (status.value.isNotEmpty && r.status != status.value) return false;
      if (term.isEmpty) return true;

      return [
        r.guestName,
        r.phone,
        r.roomNumber,
      ].any((value) => value.toLowerCase().contains(term));
    }).toList();
  }

  // ============================================================
  // LOAD
  // ============================================================

  /// [quiet]: auto refresh, keeps the list and doesn't show errors over it
  Future<void> load({bool quiet = false}) async {
    final hid = _hotelId;

    if (hid.isEmpty || ndid.isEmpty) {
      errorMessage.value = hid.isEmpty
          ? 'No hotel selected'
          : 'Hotel details are still loading, pull to refresh';
      isLoading.value = false;
      return;
    }

    if (isRefreshing.value) return;

    if (requests.isEmpty && !quiet) isLoading.value = true;
    isRefreshing.value = true;

    try {
      final result = await _service.getGuestRequests(hid: hid, ndid: ndid);

      if (hid != _hotelId) return;

      // newest first (copy: the parsed list can be unmodifiable)
      final sorted = [...result]
        ..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );

      requests.assignAll(sorted);
      errorMessage.value = null;
    } catch (e) {
      debugPrint('GUEST REQUESTS ERROR: $e');

      if (hid != _hotelId) return;

      if (!quiet || requests.isEmpty) {
        errorMessage.value = e is ApiException
            ? e.message
            : 'Unable to load guest requests. Please try again.';
      }
    } finally {
      isRefreshing.value = false;
      if (hid == _hotelId) isLoading.value = false;
    }
  }
}
