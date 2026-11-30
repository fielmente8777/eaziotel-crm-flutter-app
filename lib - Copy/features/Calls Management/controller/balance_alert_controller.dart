// ============================================================
// CALLING BALANCE ALERT CONTROLLER (web: BalanceAlertDialog.jsx)
//
// Checks when the app opens, every 30 minutes and when the app comes back.
// Balance low / used up -> pop-up. Closing it hides it for that alertKey
// (level + date), so it returns tomorrow, or today if low becomes empty.
// Any error here stays silent: this pop-up must never block the app.
// ============================================================

import 'dart:async';

import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/balance_alert_model.dart';
import '../screen/widgets/balance_alert_dialog.dart';
import '../services/call_service.dart';

class BalanceAlertController extends GetxController
    with WidgetsBindingObserver {
  static const _recheckEvery = Duration(minutes: 30);

  /// App reopened again and again -> at most one call in this time
  static const _minGap = Duration(minutes: 1);

  final CallService _service = CallService();

  late final DashboardController _dashboard;
  Worker? _userWorker;
  Timer? _timer;
  DateTime? _lastCheck;
  bool _checking = false;
  bool _dialogOpen = false;

  @override
  void onInit() {
    super.onInit();
    _dashboard = Get.find<DashboardController>();
    WidgetsBinding.instance.addObserver(this);

    // Who is logged in comes later (getUser), and changes on switch account
    _userWorker = ever(_dashboard.user, (_) => check(force: true));
    _timer = Timer.periodic(_recheckEvery, (_) => check(force: true));
    check();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _userWorker?.dispose();
    _timer?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  String? get _storageKey {
    final ndid = _dashboard.user.value?.profile.ndid ?? '';
    final email = _dashboard.authUser.value?.email ?? '';
    if (ndid.isEmpty || email.isEmpty) return null;
    return 'balanceAlert:dismissed:$ndid:$email';
  }

  Future<void> check({bool force = false}) async {
    final key = _storageKey;
    if (key == null || _checking || _dialogOpen) return;

    final now = DateTime.now();
    if (!force && _lastCheck != null && now.difference(_lastCheck!) < _minGap) {
      return;
    }

    _checking = true;
    _lastCheck = now;
    try {
      final alert = await _service.getBalanceAlert();
      if (isClosed || !alert.shouldShow) return;

      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(key) == alert.alertKey) return;

      await _show(alert, key, prefs);
    } catch (e) {
      debugPrint('BALANCE ALERT ERROR: $e');
    } finally {
      _checking = false;
    }
  }

  Future<void> _show(
    BalanceAlert alert,
    String key,
    SharedPreferences prefs,
  ) async {
    final context = ApiErrorHandler.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    _dialogOpen = true;
    try {
      await showBalanceAlertDialog(context, alert);
      // closed in any way (button, back, outside tap) = hidden for this key
      await prefs.setString(key, alert.alertKey);
    } finally {
      _dialogOpen = false;
    }
  }
}
