// ============================================================
// EMAIL TEMPLATES CONTROLLER  (web: EmailMarketing/components/TemplatesList.jsx)
// Saved templates, searched by name, paged; delete asks first (screen).
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailTemplatesController extends GetxController with EmailHotel {
  final templates = <EmailTemplate>[].obs;
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final search = ''.obs;
  final deletingId = RxnString();

  EmailPage _page = const EmailPage();
  Timer? _debounce;
  Worker? _hotelWorker;
  int _loadId = 0;

  bool get hasMore => _page.hasMore;

  @override
  void onInit() {
    super.onInit();
    load();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) {
      templates.clear();
      load();
    });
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
    _debounce = Timer(const Duration(milliseconds: 350), () {
      templates.clear();
      load();
    });
  }

  Future<void> load({bool more = false}) async {
    if (more && (!hasMore || isLoadingMore.value)) return;
    final id = ++_loadId;
    more ? isLoadingMore.value = true : isLoading.value = templates.isEmpty;
    try {
      final res = await EmailMarketingService.getTemplates(
        hid,
        page: more ? _page.page + 1 : 1,
        search: search.value.trim(),
      );
      if (id != _loadId) return;
      more ? templates.addAll(res.items) : templates.assignAll(res.items);
      _page = res.page;
      error.value = null;
    } catch (e) {
      if (id != _loadId) return;
      if (!more) {
        error.value = EmailMarketingService.errorText(
          e,
          "Couldn't load your templates.",
        );
      }
    } finally {
      if (id == _loadId) {
        isLoading.value = false;
        isLoadingMore.value = false;
      }
    }
  }

  /// A template saved in the studio shows at the top straight away
  void upsert(EmailTemplate t) {
    final i = templates.indexWhere((x) => x.id == t.id);
    i >= 0 ? templates[i] = t : templates.insert(0, t);
  }

  Future<void> delete(EmailTemplate t) async {
    deletingId.value = t.id;
    try {
      await EmailMarketingService.deleteTemplate(hid, t.id);
      templates.removeWhere((x) => x.id == t.id);
      AppSnackbar.success('Template deleted');
    } catch (e) {
      AppSnackbar.error(
        'Not deleted',
        message: EmailMarketingService.errorText(
          e,
          'Could not delete the template.',
        ),
      );
    } finally {
      deletingId.value = null;
    }
  }
}
