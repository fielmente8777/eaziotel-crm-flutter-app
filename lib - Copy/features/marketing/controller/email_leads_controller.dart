// ============================================================
// EMAIL LEADS CONTROLLER  (web: EmailMarketing/components/RecipientsPanel.jsx)
// Leads that have an email. Pick some (or every one matching the search),
// they become a recipient batch, then the compose opens.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_compose_controller.dart';
import 'email_marketing_controller.dart';

class EmailLeadsController extends GetxController with EmailHotel {
  final leads = <LeadRecipient>[].obs;
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final search = ''.obs;
  final selected = <String>{}.obs;

  /// every lead matching the search, not only the loaded ones
  final allMatching = false.obs;
  final isPreparing = false.obs;

  EmailPage _page = const EmailPage();
  Timer? _debounce;
  Worker? _hotelWorker;
  int _loadId = 0;

  int get total => _page.total;
  bool get hasMore => _page.hasMore;
  int get selectedCount => allMatching.value ? total : selected.length;

  @override
  void onInit() {
    super.onInit();
    load();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) => _restart());
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _hotelWorker?.dispose();
    super.onClose();
  }

  void onSearch(String value) {
    search.value = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _restart);
  }

  /// a new search starts again from page 1 with nothing selected
  void _restart() {
    selected.clear();
    allMatching.value = false;
    leads.clear();
    load();
  }

  Future<void> load({bool more = false}) async {
    if (more && (!hasMore || isLoadingMore.value)) return;
    final id = ++_loadId;
    more ? isLoadingMore.value = true : isLoading.value = leads.isEmpty;
    try {
      final res = await EmailMarketingService.getLeads(
        hid,
        page: more ? _page.page + 1 : 1,
        search: search.value.trim(),
      );
      if (id != _loadId) return;
      more ? leads.addAll(res.items) : leads.assignAll(res.items);
      _page = res.page;
      error.value = null;
    } catch (e) {
      if (id != _loadId) return;
      if (!more) {
        error.value = EmailMarketingService.errorText(
          e,
          "Couldn't load your leads.",
        );
      }
    } finally {
      if (id == _loadId) {
        isLoading.value = false;
        isLoadingMore.value = false;
      }
    }
  }

  void toggle(String id) {
    if (allMatching.value) return;
    selected.contains(id) ? selected.remove(id) : selected.add(id);
  }

  void toggleAllMatching() {
    allMatching.toggle();
    if (allMatching.value) selected.clear();
  }

  void clearSelection() {
    selected.clear();
    allMatching.value = false;
  }

  /// null = failed (message shown)
  Future<ComposeAudience?> prepare() async {
    if (selectedCount == 0 || isPreparing.value) return null;
    isPreparing.value = true;
    try {
      final batch = allMatching.value
          ? await EmailMarketingService.batchFromSearch(
              hid,
              search.value.trim(),
            )
          : await EmailMarketingService.batchFromLeads(hid, selected.toList());
      return ComposeAudience(
        batchId: batch.batchId,
        count: batch.count > 0 ? batch.count : selectedCount,
        label: 'selected leads',
      );
    } catch (e) {
      AppSnackbar.error(
        'Not ready',
        message: EmailMarketingService.errorText(
          e,
          'Could not prepare the recipients. Please try again.',
        ),
      );
      return null;
    } finally {
      isPreparing.value = false;
    }
  }
}
