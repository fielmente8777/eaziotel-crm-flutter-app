// ============================================================
// PLAN BUILDER CONTROLLER  (like the web Billing page)
//
//   1. Base plan     : BASIC / PRO (ENTERPRISE = talk to sales)
//   2. Add-on apps   : already purchased ones -> "Purchased"
//   3. Team seats    : ₹500 / seat / mahina
//   4. Billing cycle : Monthly 5% | Quarterly 10% | 6 Months 15% | Yearly 40%
//   Total = (plan + new apps + seats) × months − discount + 18% GST
//
//   Pay -> create-order -> Razorpay -> verify-payment -> subscription taaza
//
// Razorpay works only on Android / iOS. The key comes from a config file,
// like the web dashboard: lib/core/config/app_env.dart (like env.js)
// ============================================================

import 'dart:io';

import 'package:eazotel/env.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/setting_screen/whatsapp/models/whatsapp_action_response.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../model/billing_models.dart';
import '../model/subscription_model.dart';
import 'services/billing_service.dart';
import 'subscription_controller.dart';

class PlanBuilderController extends GetxController {
  static const int teamSeatPrice = 500;
  static const int gstPercent = 18;
  static const String salesWhatsappUrl = 'https://wa.me/+919501868775';

  /// Razorpay Key ID from .env (through app_env.dart)
  static String get razorpayKey => Env.razorpayKeyId;

  final SubscriptionController subscriptionController =
      Get.isRegistered<SubscriptionController>()
      ? Get.find<SubscriptionController>()
      : Get.put(SubscriptionController());

  SubscriptionModel? get subscription => subscriptionController.subscription;

  // ============================================================
  // DATA
  // ============================================================

  final plans = <BillingPlan>[].obs;
  final apps = <BillingApp>[].obs;
  final isLoading = true.obs;
  final loadError = false.obs;

  // ============================================================
  // CHOICES
  // ============================================================

  final selectedPlan = Rxn<BillingPlan>();

  /// The current plan (not charged again). A new plan was chosen -> null
  final activePlanId = RxnString();

  /// true = the user picked a different plan (same as web: the old add-ons
  /// no longer count as purchased, so they show "Add" and can be bought
  /// again with the new plan)
  final planChanged = false.obs;

  final selectedAppIds = <String>{}.obs;
  final teamCount = 0.obs;
  final cycle = BillingCycle.month.obs;
  final isProcessing = false.obs;

  Razorpay? _razorpay;

  /// What was sent when payment started (verify needs the same)
  ({String planId, List<String> appIds, int validFor})? _pending;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _razorpay?.clear();
    super.onClose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> load() async {
    isLoading.value = true;
    loadError.value = false;

    try {
      // Plans and the user's subscription load together. The selection below
      // needs the subscription, so wait for it (otherwise no plan gets
      // selected and every add-on stays locked).
      final results = await Future.wait([
        BillingService.getPlans(),
        _waitForSubscription(),
      ]);
      final result =
          results.first as ({List<BillingPlan> plans, List<BillingApp> apps});
      plans.assignAll(result.plans);
      apps.assignAll(result.apps);
      cycle.value = _defaultCycle();
      planChanged.value = false;

      // The current plan + purchased apps are pre-selected (same as web).
      // The current plan may be missing from the list (e.g. ENTERPRISE at
      // price 0); it still counts as selected, so add-ons can be added to it.
      final current = subscription?.plan.id ?? '';
      selectedPlan.value =
          plans.firstWhereOrNull((p) => p.id == current) ?? _currentPlan();
      // Renew: the plan is charged (the current plan is not counted)
      activePlanId.value = current.isEmpty || isRenewal ? null : current;
      selectedAppIds
        ..clear()
        ..addAll(
          (subscription?.apps ?? const <SubscriptionAppModel>[])
              .map((a) => a.appId)
              .where((id) => id.isNotEmpty),
        );
    } catch (e) {
      debugPrint('PLAN BUILDER: load error: $e');
      loadError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Waits until SubscriptionController has its data (loads it if needed).
  Future<void> _waitForSubscription() async {
    final c = subscriptionController;
    if (c.isLoading.value) {
      await c.isLoading.stream
          .firstWhere((loading) => !loading)
          .timeout(const Duration(seconds: 30), onTimeout: () => false);
    } else if (c.data.value == null) {
      await c.load();
    }
  }

  /// The user's current plan built from the subscription (null if none)
  BillingPlan? _currentPlan() {
    final p = subscription?.plan;
    if (p == null || p.id.isEmpty) return null;
    return BillingPlan(
      id: p.id,
      name: p.name,
      price: p.price,
      support: p.support,
      teamMembers: p.teamMembers,
      aiCreditsMonthly: p.aiCreditsMonthly,
      maxLeadsPerMonth: p.maxLeadsPerMonth,
    );
  }

  // ============================================================
  // GETTERS
  // ============================================================

  /// Paid plans (same as web: plans with price 0 are not shown)
  List<BillingPlan> get visiblePlans =>
      plans.where((p) => p.price > 0 || p.isEnterprise).toList();

  int get remainingDays {
    final end = subscription?.endDate;
    if (end == null) return 0;
    final days = end.difference(DateTime.now()).inHours / 24;
    return days <= 0 ? 0 : days.ceil();
  }

  /// Same as web: cycle starting from the remaining days
  BillingCycle _defaultCycle() {
    final months = (remainingDays / 30).floor().clamp(1, 1 << 20);
    if (months == 1) return BillingCycle.month;
    if (months == 3) return BillingCycle.quarter;
    return BillingCycle.sixMonth;
  }

  /// Bought with the current plan. After a different plan is picked, nothing
  /// counts as purchased (same as web).
  bool isPurchasedApp(String appId) =>
      !planChanged.value &&
      (subscription?.apps ?? const <SubscriptionAppModel>[]).any(
        (a) => a.appId == appId,
      );

  /// This plan is active now (and has not expired)
  bool isPurchasedPlan(String planId) {
    final s = subscription;
    final end = s?.endDate;
    return s != null &&
        s.plan.id == planId &&
        end != null &&
        end.isAfter(DateTime.now());
  }

  Iterable<String> get _purchasedIds =>
      purchasedApps.map((a) => a.appId).where((id) => id.isNotEmpty);

  bool get appsLocked => selectedPlan.value == null;

  bool get isCurrentPlan =>
      selectedPlan.value != null &&
      selectedPlan.value!.id == activePlanId.value;

  /// New apps (not purchased before)
  /// Plan expired (or there is none): previously bought add-ons must be bought
  /// again, so they are also counted in the "add-on" list
  bool get isRenewal => remainingDays == 0;

  /// Add-ons taken in this order. On renew, the purchased ones too (the user can
  /// remove them), otherwise only new ones.
  List<BillingApp> get newApps => apps
      .where(
        (a) =>
            selectedAppIds.contains(a.id) &&
            (isRenewal || !isPurchasedApp(a.id)),
      )
      .toList();

  /// "Already active" apps (empty after a different plan is picked)
  List<SubscriptionAppModel> get purchasedApps => planChanged.value
      ? const <SubscriptionAppModel>[]
      : subscription?.apps ?? const <SubscriptionAppModel>[];

  num get teamCost => teamCount.value * teamSeatPrice;

  num get appsTotal => newApps.fold<num>(0, (sum, a) => sum + a.price);

  num get subtotal {
    final plan = selectedPlan.value;
    if (plan == null) return 0;
    return ((isCurrentPlan ? 0 : plan.price) + appsTotal + teamCost) *
        cycle.value.months;
  }

  num get discountAmount => subtotal * cycle.value.discount / 100;

  num get gstAmount => (subtotal - discountAmount) * gstPercent / 100;

  num get total => subtotal - discountAmount + gstAmount;

  /// Same as web: at least one new app is needed
  /// Renew: the plan alone is fine. Otherwise (same as web) at least one new app.
  bool get canPay =>
      !isProcessing.value &&
      (isRenewal ? selectedPlan.value != null : newApps.isNotEmpty);

  // ============================================================
  // ACTIONS
  // ============================================================

  void selectPlan(BillingPlan plan) {
    if (plan.isEnterprise || isPurchasedPlan(plan.id)) return;

    // Read before planChanged turns on (after that nothing counts as purchased)
    final previouslyBought = _purchasedIds.toList();

    // Same as web: new plan -> the old add-ons are no longer "Purchased",
    // all apps show "Add", and the full plan price is charged
    selectedAppIds.clear();
    activePlanId.value = null;
    planChanged.value = true;
    selectedPlan.value = plan;

    // Renew: previously bought add-ons are pre-selected (the user can remove them)
    if (isRenewal) selectedAppIds.addAll(previouslyBought);
  }

  void toggleApp(BillingApp app) {
    // An app bought in the current plan cannot be removed; on renew anything goes
    if (appsLocked || (!isRenewal && isPurchasedApp(app.id))) return;
    selectedAppIds.contains(app.id)
        ? selectedAppIds.remove(app.id)
        : selectedAppIds.add(app.id);
  }

  void changeTeam(int delta) =>
      teamCount.value = (teamCount.value + delta).clamp(0, 999);

  // ============================================================
  // PAY
  // ============================================================

  static bool get paymentSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> pay() async {
    final plan = selectedPlan.value;
    if (!canPay || plan == null) return;

    if (!paymentSupported) {
      _toast(
        'Pay from the mobile app',
        'Payments open in Razorpay, which works on Android and iOS. '
            'Please complete this purchase from your phone.',
      );
      return;
    }

    isProcessing.value = true;

    final appIds = newApps.map((a) => a.id).toList();
    final months = cycle.value.months;

    try {
      final order = await BillingService.createOrder(
        planId: plan.id,
        appIds: appIds,
        validFor: months,
        discount: cycle.value.discount,
        teamCount: teamCount.value,
        teamCost: teamCost,
        gst: gstPercent,
      );

      // Key: the server's if it sent one, otherwise the one from .env (at build time)
      final key = order.keyId.isNotEmpty ? order.keyId : razorpayKey;
      if (key.isEmpty) {
        isProcessing.value = false;
        _toast(
          'Payment is not set up',
          'The Razorpay key is missing (lib/core/config/app_env.dart).',
          error: true,
        );
        return;
      }

      _pending = (planId: plan.id, appIds: appIds, validFor: months);

      _razorpay ??= Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onError)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onWallet);
      _razorpay!.open({
        'key': key,
        'amount': order.amountInPaise,
        'currency': 'INR',
        'name': 'Eazotel Technologies Pvt Ltd',
        'description': '${plan.name} plan',
        'order_id': order.orderId,
        'theme': {'color': '#152547'},
      });
    } catch (e) {
      isProcessing.value = false;
      _toast(
        'Could not start payment',
        _errorText(e, 'Something went wrong. Please try again.'),
        error: true,
      );
    }
  }

  Future<void> _onSuccess(PaymentSuccessResponse r) async {
    final pending = _pending;
    try {
      if (pending == null) throw Exception('Missing order details');

      await BillingService.verifyPayment(
        paymentId: r.paymentId ?? '',
        orderId: r.orderId ?? '',
        signature: r.signature ?? '',
        validFor: pending.validFor,
        planId: pending.planId,
        appIds: pending.appIds,
      );

      // Refresh the subscription and the dashboard (an expired-plan gate opens)
      await subscriptionController.load();
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().getUser();
      }

      _goToDashboard();
      _toast('Payment successful', 'Your plan has been updated.');
    } catch (e) {
      debugPrint('PLAN BUILDER: verify error: $e');
      _toast(
        'Payment received, not confirmed yet',
        'Your payment went through but we could not confirm it yet. '
            'Please contact support with payment ID ${r.paymentId ?? ''}.',
        error: true,
      );
    } finally {
      _pending = null;
      isProcessing.value = false;
    }
  }

  void _onError(PaymentFailureResponse r) {
    _pending = null;
    isProcessing.value = false;

    // Closed by the user, so do not show an error
    if (r.code == Razorpay.PAYMENT_CANCELLED) return;

    _toast(
      'Payment failed',
      (r.message ?? '').trim().isEmpty ? 'Please try again.' : r.message!,
      error: true,
    );
  }

  void _onWallet(ExternalWalletResponse r) {
    _toast(
      'Opening ${r.walletName ?? 'wallet'}',
      'Complete the payment there.',
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// After a successful payment: close the plan screens and open the
  /// Home tab of the dashboard (the first route of the app).
  void _goToDashboard() {
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeTab(0);
    }
    Get.until((route) => route.isFirst);
  }

  String _errorText(Object e, String fallback) {
    if (e is ApiException) return WhatsappActionResponse.errorOf(e, fallback);
    final text = '$e'.replaceFirst('Exception: ', '').trim();
    return text.isEmpty || text.length > 200 ? fallback : text;
  }

  void _toast(String title, String message, {bool error = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
      backgroundColor: error ? const Color(0xFFEF4444) : null,
      colorText: error ? Colors.white : null,
      duration: const Duration(seconds: 4),
    );
  }
}
