// ============================================================
// AI WALLET CONTROLLER  (web: pages/AiWallet/AiWallet.jsx)
// Balance + packages, transaction history (paged) and recharge with
// Razorpay. The wallet belongs to the account, not to a hotel.
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/env.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../models/ai_wallet_models.dart';
import '../services/ai_wallet_service.dart';

class AiWalletController extends GetxController {
  AiWalletController({
    Future<AiWalletData> Function()? fetchWallet,
    Future<CreditTransactionPage> Function(int page)? fetchTransactions,
  }) : _fetchWallet = fetchWallet ?? AiWalletService.getWallet,
       _fetchTransactions =
           fetchTransactions ??
           ((page) => AiWalletService.getTransactions(page: page));

  final Future<AiWalletData> Function() _fetchWallet;
  final Future<CreditTransactionPage> Function(int page) _fetchTransactions;
  bool _walletRequestActive = false;
  bool _txRequestActive = false;
  bool _retryTxReset = true;
  // ============================================================
  // STATE
  // ============================================================

  final data = Rxn<AiWalletData>();
  final isLoading = true.obs;
  final error = RxnString();

  final transactions = <CreditTransaction>[].obs;
  final isTxLoading = true.obs;
  final isTxLoadingMore = false.obs;
  final txError = RxnString();
  int _txPage = 0;
  bool _txHasMore = true;

  /// id of the package being paid for
  final payingPackageId = RxnString();

  Razorpay? _razorpay;
  RechargeOrder? _order;

  AiWallet? get wallet => data.value?.wallet;
  bool get canRecharge =>
      !isLoading.value &&
      error.value == null &&
      data.value?.isPreview == false &&
      wallet != null &&
      !wallet!.isSuspended;
  bool get isPaying => payingPackageId.value != null;
  bool get hasMoreTransactions => _txHasMore;

  /// Made when the wallet screen opens, so every visit loads fresh data
  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  @override
  void onClose() {
    _razorpay?.clear();
    super.onClose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  /// Pull to refresh, and after a payment
  Future<void> refreshAll() async {
    await Future.wait([loadWallet(), loadTransactions(reset: true)]);
  }

  Future<void> loadWallet() async {
    if (_walletRequestActive) return;
    _walletRequestActive = true;
    isLoading.value = true;
    error.value = null;
    try {
      data.value = await _fetchWallet();
    } catch (e) {
      error.value = AiWalletService.errorText(
        e,
        "Couldn't load your AI wallet.",
      );
    } finally {
      _walletRequestActive = false;
      isLoading.value = false;
    }
  }

  /// [reset] = start again from page 1, else the next page
  Future<void> loadTransactions({bool reset = false}) async {
    if (_txRequestActive) return;
    if (!reset && (!_txHasMore || isTxLoadingMore.value)) return;
    _txRequestActive = true;
    _retryTxReset = reset;
    txError.value = null;

    if (reset) {
      isTxLoading.value = true;
      txError.value = null;
    } else {
      isTxLoadingMore.value = true;
    }

    try {
      final page = await _fetchTransactions(reset ? 1 : _txPage + 1);
      if (reset) {
        transactions.assignAll(page.items);
      } else {
        transactions.addAll(page.items);
      }
      _txPage = page.page;
      _txHasMore = page.hasMore;
    } catch (e) {
      txError.value = e is ApiException && e.statusCode == 404
          ? 'Transaction history is not available yet.'
          : AiWalletService.errorText(e, "Couldn't load the history.");
    } finally {
      _txRequestActive = false;
      isTxLoading.value = false;
      isTxLoadingMore.value = false;
    }
  }

  Future<void> retryTransactions() => loadTransactions(reset: _retryTxReset);

  // ============================================================
  // RECHARGE
  // order (server) -> Razorpay checkout -> verify (server) -> reload.
  // Only the server adds credits, after checking the payment.
  // ============================================================

  Future<void> recharge(CreditPackage pack) async {
    if (isPaying || !canRecharge) return;

    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      AppSnackbar.info(
        'Pay from the mobile app',
        message: 'Razorpay works on Android and iOS.',
      );
      return;
    }

    payingPackageId.value = pack.id;
    try {
      final order = await AiWalletService.createRecharge(pack.id);
      final key = order.keyId.isNotEmpty ? order.keyId : Env.razorpayKeyId;
      if (key.isEmpty || order.orderId.isEmpty) {
        throw Exception('No order');
      }
      _order = order;

      _razorpay ??= Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onFailed)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});

      _razorpay!.open({
        'key': key,
        'order_id': order.orderId,
        'amount': order.amountPaise,
        'currency': order.currency,
        'name': 'Eazotel AI credits',
        'description': '${order.packageName}: ${order.credits} credits',
        'theme': {'color': '#2563EB'},
      });
    } catch (e) {
      payingPackageId.value = null;
      AppSnackbar.error(
        'Could not start the payment',
        message: AiWalletService.errorText(e, 'Please try again.'),
      );
    }
  }

  Future<void> _onPaid(PaymentSuccessResponse r) async {
    try {
      final result = await AiWalletService.verifyRecharge(
        orderId: r.orderId ?? '',
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
      );
      if (result.pending) {
        AppSnackbar.info(
          'Payment received',
          message: 'Your credits will be added as soon as it is confirmed.',
        );
      } else {
        final credits = result.credits > 0
            ? result.credits
            : _order?.credits ?? 0;
        AppSnackbar.success(
          'Credits added',
          message: '$credits AI credits added to your wallet',
        );
      }
    } catch (_) {
      // paid, but verify failed: the server webhook still adds the credits
      AppSnackbar.info(
        'Payment received',
        message: 'Your balance will update shortly.',
      );
    } finally {
      payingPackageId.value = null;
      _order = null;
      await refreshAll();
    }
  }

  void _onFailed(PaymentFailureResponse r) {
    payingPackageId.value = null;
    _order = null;
    if (r.code == Razorpay.PAYMENT_CANCELLED) return;
    AppSnackbar.error(
      'Payment failed',
      message: (r.message ?? '').trim().isEmpty
          ? 'Please try again.'
          : r.message!,
    );
  }
}
