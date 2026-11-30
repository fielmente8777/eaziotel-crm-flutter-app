// ============================================================
// EXOTEL PANEL CONTROLLER (web: IntegrationPanels.jsx ExotelPanel)
//
// overview : balance + keys + number, from gian
//            (gian asks Exotel at most once a minute; Refresh skips that)
// usage    : last 30 days from our own calls list, so it shows even when
//            Exotel cannot be asked
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/models/callAnalytisResponceModel.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../models/exotel_overview.dart';
import '../services/integration_setting_service.dart';

class ExotelPanelController extends GetxController {
  final overview = Rxn<ExotelOverview>();
  final isLoading = true.obs;
  final isRefreshing = false.obs;

  /// Could not load (null = fine)
  final error = RxnString();

  /// 404: the running server has no overview yet
  final notOnServer = false.obs;

  final usage = Rxn<CallSummary>();
  final isUsageLoading = true.obs;

  DashboardController get _dashboard => Get.find<DashboardController>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    await Future.wait([_loadOverview(), _loadUsage()]);
  }

  Future<void> _loadOverview() async {
    isLoading.value = overview.value == null;
    error.value = null;
    notOnServer.value = false;
    try {
      overview.value = await IntegrationSettingService.getExotelOverview();
    } on ApiException catch (e) {
      debugPrint('EXOTEL OVERVIEW ERROR: $e');
      if (e.statusCode == 404) {
        notOnServer.value = true;
      } else {
        error.value = "Couldn't load your Exotel account.";
      }
    } catch (e) {
      debugPrint('EXOTEL OVERVIEW ERROR: $e');
      error.value = "Couldn't load your Exotel account.";
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadUsage() async {
    final hid = _dashboard.selectedHotelId.value;
    if (hid.isEmpty) {
      isUsageLoading.value = false;
      return;
    }
    isUsageLoading.value = true;
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final result = await _dashboard.apiService.getCallAnalytics(
        hotelId: hid,
        from: today.subtract(const Duration(days: 29)),
        to: DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
      );
      usage.value = result.doc?.summary;
    } catch (e) {
      debugPrint('EXOTEL USAGE ERROR: $e');
    } finally {
      isUsageLoading.value = false;
    }
  }

  /// Refresh button: asks Exotel again now, keeps the last answer on failure
  Future<void> refreshBalance() async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;
    try {
      overview.value = await IntegrationSettingService.getExotelOverview(
        fresh: true,
      );
      AppSnackbar.success('Checked with Exotel');
    } catch (e) {
      debugPrint('EXOTEL REFRESH ERROR: $e');
      AppSnackbar.error('Could not reach Exotel');
    } finally {
      isRefreshing.value = false;
    }
  }
}
