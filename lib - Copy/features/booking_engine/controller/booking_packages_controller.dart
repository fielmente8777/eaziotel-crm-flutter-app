import 'package:eazotel/features/booking_engine/controller/booking_controller_mixin.dart';
import 'package:eazotel/features/booking_engine/models/booking_packages_response_model.dart';
import 'package:eazotel/features/booking_engine/services/booking_engine_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

// ============================================================
// PRICE (MEAL) PACKAGES CONTROLLER  (web: PricePackage.jsx)
// ============================================================

class MealPackagesController extends GetxController
    with BookingControllerMixin {
  // ============================================================
  // PACKAGES RESPONSE (full API response is stored here)
  // ============================================================

  final packagesResponse = Rxn<MealPackagesResponseModel>();

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final isSaving = false.obs;

  /// planId being deleted ('' = none)
  final deletingId = ''.obs;

  /// Tab: all / current / upcoming / expired
  final filter = 'all'.obs;

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  String get today => _day.format(DateTime.now());

  List<MealPackageModel> get packages =>
      packagesResponse.value?.packages ?? const <MealPackageModel>[];

  int count(String status) =>
      packages.where((p) => p.statusKey(today) == status).length;

  List<MealPackageModel> get shown => filter.value == 'all'
      ? packages
      : packages.where((p) => p.statusKey(today) == filter.value).toList();

  @override
  void onInit() {
    super.onInit();
    getPackages();
  }

  // ============================================================
  // GET PACKAGES
  // ============================================================

  Future<void> getPackages({bool silent = false}) async {
    if (hid.isEmpty) {
      errorMessage.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    try {
      // API CALL
      final response = await BookingEngineService.getMealPackages(hid: hid);
      // STORE RESPONSE
      packagesResponse.value = response;
    } catch (e) {
      errorMessage.value = errorText(e, 'Could not load the packages.');
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // ADD PACKAGE (this API takes the photos as base64, not URLs)
  // ============================================================

  Future<String?> addPackage({
    required String name,
    required String description,
    required String price,
    required DateTime start,
    required DateTime end,
    required List<XFile> photos,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;

    try {
      final images = <String>[for (final f in photos) await toBase64(f)];

      final response = await BookingEngineService.createMealPackage(
        hid: hid,
        body: {
          'packageName': name.trim(),
          'packageDesc': description.trim(),
          'packagePrice': price,
          'packageImage': images,
          'planStart': _day.format(start),
          'planEnd': _day.format(end),
          'isPerRoom': 'false',
        },
      );
      if (!response.isSuccess) {
        return response.message ?? 'Could not add the package.';
      }

      await getPackages(silent: true);
      toast('Package added');
      return null;
    } catch (e) {
      return errorText(e, 'Could not add the package.');
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // DELETE PACKAGE
  // ============================================================

  Future<void> deletePackage(MealPackageModel pack) async {
    final id = pack.planId ?? '';
    if (id.isEmpty || deletingId.value.isNotEmpty) return;
    deletingId.value = id;

    try {
      final response = await BookingEngineService.deleteMealPackage(
        hid: hid,
        planId: id,
      );
      if (!response.isSuccess) {
        toast(response.message ?? 'Could not delete the package.', error: true);
        return;
      }
      await getPackages(silent: true);
      toast('Package deleted');
    } catch (e) {
      toast(errorText(e, 'Could not delete the package.'), error: true);
    } finally {
      deletingId.value = '';
    }
  }

  @override
  void onClose() {
    packagesResponse.value = null;
    super.onClose();
  }
}

// ============================================================
// ADS PACKAGES CONTROLLER  (web: AdsPackages.jsx)
// ============================================================

class AdPackagesController extends GetxController with BookingControllerMixin {
  // ============================================================
  // PACKAGES RESPONSE (full API response is stored here)
  // ============================================================

  final packagesResponse = Rxn<AdPackagesResponseModel>();

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final isSaving = false.obs;

  /// packageId being deleted ('' = none)
  final deletingId = ''.obs;

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  List<AdPackageModel> get packages =>
      packagesResponse.value?.packages ?? const <AdPackageModel>[];

  @override
  void onInit() {
    super.onInit();
    getPackages();
  }

  Future<void> getPackages({bool silent = false}) async {
    if (hid.isEmpty) {
      errorMessage.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    try {
      // API CALL
      final response = await BookingEngineService.getAdPackages(hid: hid);
      // STORE RESPONSE
      packagesResponse.value = response;
    } catch (e) {
      errorMessage.value = errorText(e, 'Could not load the packages.');
    } finally {
      isLoading.value = false;
    }
  }

  /// Photos are uploaded first; the API gets their URLs (same as web)
  Future<String?> addPackage({
    required String name,
    required String description,
    required String inclusion,
    required String itinerary,
    required String guests,
    required String days,
    required String nights,
    required String price,
    required DateTime start,
    required DateTime end,
    required List<XFile> photos,
  }) async {
    if (isSaving.value) return null;
    isSaving.value = true;

    try {
      final images = await uploadImages(photos);

      final response = await BookingEngineService.createAdPackage(
        hid: hid,
        body: {
          'packageName': name.trim(),
          'packageDesc': description.trim(),
          'packageInclusion': inclusion.trim(),
          'packageItinerary': itinerary.trim(),
          'packageguests': guests,
          'packagePrice': price,
          'NoofDays': days,
          'NoofNight': nights,
          'packageImage': images,
          'packageStart': _day.format(start),
          'packageEnd': _day.format(end),
          'roomTypeProvided': '1',
        },
      );
      if (!response.isSuccess) {
        return response.message ?? 'Could not add the package.';
      }

      await getPackages(silent: true);
      toast('Package added');
      return null;
    } catch (e) {
      return errorText(e, 'Could not add the package.');
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deletePackage(AdPackageModel pack) async {
    final id = pack.packageId ?? '';
    if (id.isEmpty || deletingId.value.isNotEmpty) return;
    deletingId.value = id;

    try {
      final response = await BookingEngineService.deleteAdPackage(
        hid: hid,
        packageId: id,
      );
      if (!response.isSuccess) {
        toast(response.message ?? 'Could not delete the package.', error: true);
        return;
      }
      await getPackages(silent: true);
      toast('Package deleted');
    } catch (e) {
      toast(errorText(e, 'Could not delete the package.'), error: true);
    } finally {
      deletingId.value = '';
    }
  }

  @override
  void onClose() {
    packagesResponse.value = null;
    super.onClose();
  }
}

/// "2026-10-23" -> "23 Oct 2026" (shown on package cards)
String bookingDateLabel(String? value) {
  final date = DateTime.tryParse(value ?? '');
  return date == null ? (value ?? '') : DateFormat('d MMM yyyy').format(date);
}

/// Shared look for "No hotel" etc. (kept here so screens stay small)
const EdgeInsets bookingPagePadding = EdgeInsets.fromLTRB(16, 16, 16, 96);
