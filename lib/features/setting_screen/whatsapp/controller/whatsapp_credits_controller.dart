// ============================================================
// WHATSAPP CREDITS CONTROLLER
//
// The "brain" of the Settings > WhatsApp > Credits & Usage page.
//
//   Screen (widgets)  --->  this controller  --->  WhatsappSettingService  --->  API
//
// The page has two tabs:
//   Overview      : wallet, free messages, this month's usage   (billing API)
//   Transactions  : list of recharges, page by page              (transactions API)
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/env.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../models/whatsapp_action_response.dart';
import '../models/whatsapp_billing.dart';
import '../screen/widgets/credits_format.dart';
import '../services/whatsapp_setting_service.dart';

/// The two tabs of the Credits & Usage page
enum CreditsTab {
  overview('Overview'),
  transactions('Transactions');

  const CreditsTab(this.label);

  final String label;
}

class WhatsappCreditsController extends GetxController {
  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  String get hid => dashboard.selectedHotelId.value;

  /// Which tab is open now
  final selectedTab = CreditsTab.overview.obs;

  @override
  void onInit() {
    super.onInit();

    loadBilling();
    loadTransactions(page: 1);
  }

  // ============================================================
  // 1. OVERVIEW (wallet + usage)
  // ============================================================

  final isBillingLoading = true.obs;

  /// null = all good. If there is text, Overview shows that message.
  final billingError = RxnString();

  /// null = data has not come yet
  final billing = Rxn<WhatsappBilling>();

  /// Runs when the page opens and on the refresh button
  Future<void> loadBilling() async {
    isBillingLoading.value = true;
    billingError.value = null;

    try {
      final json = await WhatsappSettingService.getBilling(hid: hid);

      billing.value = WhatsappBilling.fromJson(json);
    } catch (e) {
      debugPrint('WHATSAPP CREDITS: billing error: $e');

      billingError.value = 'Unable to load credits. Please try again.';
    } finally {
      isBillingLoading.value = false;
    }
  }

  // ============================================================
  // ADD CREDITS (same flow as web WhatsAppCreditsCard)
  //   order (server) -> Razorpay checkout -> verify (server) ->
  //   reload balance + transactions (page 1)
  //   verify failed but paid -> "Payment received. Your balance will
  //   update shortly." (the server webhook still credits it)
  // ============================================================

  /// true while the order is being made / Razorpay is open
  final isPaying = false.obs;

  Razorpay? _razorpay;
  double _pendingAmount = 0;

  static bool get paymentSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void onClose() {
    _razorpay?.clear();
    super.onClose();
  }

  Future<void> addCredits(double amount) async {
    if (isPaying.value || amount < 1) return;

    if (!paymentSupported) {
      AppSnackbar.info(
        'Pay from the mobile app',
        message:
            'Razorpay works on Android and iOS. Please add credits from your phone.',
      );
      return;
    }

    isPaying.value = true;
    try {
      final order = await WhatsappSettingService.createCreditOrder(
        hid: hid,
        amount: amount,
      );
      final keyId = (order['keyId'] ?? '').toString();
      final key = keyId.isNotEmpty ? keyId : Env.razorpayKeyId;
      if (key.isEmpty || (order['orderId'] ?? '').toString().isEmpty) {
        throw Exception('Could not start payment');
      }

      _pendingAmount = amount;
      _razorpay ??= Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onFailed)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
      _razorpay!.open({
        'key': key,
        'order_id': order['orderId'].toString(),
        'amount': order['amount'],
        'currency': (order['currency'] ?? 'INR').toString(),
        'name': 'Eazotel WhatsApp',
        'description': 'WhatsApp credits',
        'theme': {'color': '#00C853'},
      });
    } catch (e) {
      isPaying.value = false;
      AppSnackbar.error(
        'Could not start payment',
        message: WhatsappActionResponse.errorOf(e, 'Please try again.'),
      );
    }
  }

  Future<void> _onPaid(PaymentSuccessResponse r) async {
    try {
      final ok = await WhatsappSettingService.verifyCreditPayment(
        orderId: r.orderId ?? '',
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
      );
      if (ok) {
        AppSnackbar.success(
          'Credits added',
          message: '${formatMoney(_pendingAmount)} added to your wallet',
        );
      } else {
        AppSnackbar.info(
          'Payment received',
          message: 'Your balance will update shortly.',
        );
      }
    } catch (e) {
      debugPrint('WHATSAPP CREDITS: verify error: $e');
      AppSnackbar.info(
        'Payment received',
        message: 'Your balance will update shortly.',
      );
    } finally {
      isPaying.value = false;
      await loadBilling();
      await loadTransactions(page: 1);
    }
  }

  void _onFailed(PaymentFailureResponse r) {
    isPaying.value = false;
    if (r.code == Razorpay.PAYMENT_CANCELLED) return; // closed by the user
    AppSnackbar.error(
      'Payment failed',
      message: (r.message ?? '').trim().isEmpty
          ? 'Please try again.'
          : r.message!,
    );
  }

  /// "See all" on Overview
  void openTransactions() => selectedTab.value = CreditsTab.transactions;

  // ============================================================
  // 2. TRANSACTIONS (list of recharges)
  // ============================================================

  /// How many entries per page
  static const int _pageSize = 10;

  final isTransactionsLoading = true.obs;

  final transactionsError = RxnString();

  /// The page shown now (items + page number + total)
  final transactions = const WhatsappTransactionPage().obs;

  Future<void> loadTransactions({required int page}) async {
    isTransactionsLoading.value = true;
    transactionsError.value = null;

    try {
      final json = await WhatsappSettingService.getTransactions(
        hid: hid,
        page: page,
        limit: _pageSize,
      );

      transactions.value = WhatsappTransactionPage.fromJson(json);
    } catch (e) {
      debugPrint('WHATSAPP CREDITS: transactions error: $e');

      transactionsError.value =
          'Unable to load transactions. Please try again.';
    } finally {
      isTransactionsLoading.value = false;
    }
  }

  bool get hasPreviousPage => transactions.value.page > 1;

  bool get hasNextPage =>
      transactions.value.page < transactions.value.totalPages;

  void previousPage() {
    if (hasPreviousPage) loadTransactions(page: transactions.value.page - 1);
  }

  void nextPage() {
    if (hasNextPage) loadTransactions(page: transactions.value.page + 1);
  }

  /// "Showing 1–4 of 4"
  String get showingLabel {
    final current = transactions.value;

    if (current.total == 0) return 'No transactions';

    final first = (current.page - 1) * _pageSize + 1;
    final last = first + current.items.length - 1;

    return 'Showing $first–$last of ${current.total}';
  }
}
