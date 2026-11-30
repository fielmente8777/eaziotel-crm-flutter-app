// ============================================================
// PAYMENT GATEWAY CONTROLLER (web: pages/Gateways/PaymentGateway.jsx)
// One page of payments, or one payment found by its order / payment id.
// Late answers (old page, old hotel) are dropped.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';

import '../models/razorpay_payment.dart';
import '../services/payment_gateway_service.dart';

class PaymentGatewayController extends GetxController {
  final DashboardController dashboard = Get.find<DashboardController>();

  final payments = <RazorpayPayment>[].obs;
  final isLoading = false.obs;
  final hasError = false.obs;
  final skip = 0.obs;
  final searchText = ''.obs;

  /// Set while a search result is showing
  final searchType = Rxn<PaymentSearchType>();
  final searchedId = ''.obs;

  int _request = 0;
  late final Worker _hotelWorker;

  String get _hid => dashboard.selectedHotelId.value;

  bool get searching => searchType.value != null;
  int get page => skip.value ~/ paymentPageSize + 1;
  bool get hasPrevious => skip.value > 0 && !isLoading.value;
  bool get hasNext => payments.length >= paymentPageSize && !isLoading.value;

  @override
  void onInit() {
    super.onInit();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) => _onHotelChanged());
    load();
  }

  /// Another hotel: its first page, not the old hotel's search or page
  void _onHotelChanged() {
    searchType.value = null;
    searchedId.value = '';
    skip.value = 0;
    load();
  }

  @override
  void onClose() {
    _hotelWorker.dispose();
    super.onClose();
  }

  Future<void> load() async {
    final hid = _hid;
    if (hid.isEmpty) return;

    final request = ++_request;
    final type = searchType.value;
    isLoading.value = true;
    hasError.value = false;
    try {
      final list = type == null
          ? await PaymentGatewayService.getPayments(hid: hid, skip: skip.value)
          : await PaymentGatewayService.findPayment(
              hid: hid,
              type: type,
              id: searchedId.value,
            );
      if (request != _request) return;
      payments.assignAll(list);
    } catch (_) {
      if (request != _request) return;
      payments.clear();
      hasError.value = true;
    } finally {
      if (request == _request) isLoading.value = false;
    }
  }

  void nextPage() {
    skip.value += paymentPageSize;
    load();
  }

  void previousPage() {
    final value = skip.value - paymentPageSize;
    skip.value = value < 0 ? 0 : value;
    load();
  }

  void search(PaymentSearchType type) {
    final id = searchText.value.trim();
    if (id.isEmpty) return;
    searchType.value = type;
    searchedId.value = id;
    load();
  }

  /// Back to the list (the page it was on)
  void clearSearch() {
    searchType.value = null;
    searchedId.value = '';
    searchText.value = '';
    load();
  }

  /// true = saved (the sheet closes). The keys are not kept anywhere here.
  Future<bool> connect({
    required String type,
    required String name,
    required String apiKey,
    required String secretKey,
  }) async {
    final failed = 'Could not connect $name';
    try {
      final reason = await PaymentGatewayService.saveKeys(
        hid: _hid,
        type: type,
        apiKey: apiKey,
        secretKey: secretKey,
      );
      if (reason != null) {
        AppSnackbar.error(failed, message: reason);
        return false;
      }
      AppSnackbar.success('$name connected');
      load();
      return true;
    } on ApiException catch (e) {
      AppSnackbar.error(failed, message: e.message);
      return false;
    } catch (_) {
      AppSnackbar.error(failed, message: 'Check the keys and try again.');
      return false;
    }
  }
}
