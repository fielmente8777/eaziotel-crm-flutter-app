// ============================================================
// CAMPAIGN DETAIL CONTROLLER  (web: components/Email/CampaignDetail.jsx,
// CampaignDeliveryBar.jsx)
// Totals, who got it (paged, by status), what didn't go out + retry.
// Refreshes itself every 5 s while sending.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailCampaignDetailController extends GetxController with EmailHotel {
  EmailCampaignDetailController(this.campaignId, {EmailCampaign? initial})
    : campaign = Rxn<EmailCampaign>(initial);

  final String campaignId;

  final Rxn<EmailCampaign> campaign;
  final delivery = Rxn<CampaignDelivery>();

  final recipients = <CampaignRecipient>[].obs;
  final isLoading = true.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final isRetrying = false.obs;

  /// '' = all, else sent / opened / clicked / failed / pending
  final filter = ''.obs;
  EmailPage _page = const EmailPage();
  int _loadId = 0;
  Timer? _live;

  static const filters = <String, String>{
    '': 'All',
    'sent': 'Sent',
    'opened': 'Opened',
    'clicked': 'Clicked',
    'failed': 'Failed',
    'pending': 'Pending',
  };

  bool get hasMore => _page.hasMore;
  int get total => _page.total;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  @override
  void onClose() {
    _live?.cancel();
    super.onClose();
  }

  Future<void> refreshAll() async {
    await Future.wait([loadCampaign(), loadDelivery(), loadRecipients()]);
  }

  Future<void> loadCampaign() async {
    try {
      final c = await EmailMarketingService.getCampaign(hid, campaignId);
      if (c != null) campaign.value = c;
    } catch (_) {
      // the header keeps what it had
    }
  }

  Future<void> loadDelivery() async {
    try {
      delivery.value = await EmailMarketingService.getDelivery(hid, campaignId);
    } catch (_) {
      delivery.value = null; // older server: no bar
    }
    _followLive();
  }

  Future<void> loadRecipients({bool more = false}) async {
    if (more && (!hasMore || isLoadingMore.value)) return;
    final id = ++_loadId;
    if (more) {
      isLoadingMore.value = true;
    } else {
      isLoading.value = recipients.isEmpty;
    }
    try {
      final res = await EmailMarketingService.getRecipients(
        hid,
        campaignId,
        status: filter.value,
        page: more ? _page.page + 1 : 1,
      );
      if (id != _loadId) return;
      more ? recipients.addAll(res.items) : recipients.assignAll(res.items);
      _page = res.page;
      error.value = null;
    } catch (e) {
      if (id != _loadId) return;
      if (!more) {
        error.value = EmailMarketingService.errorText(
          e,
          "Couldn't load who got this email.",
        );
      }
    } finally {
      if (id == _loadId) {
        isLoading.value = false;
        isLoadingMore.value = false;
      }
    }
  }

  void setFilter(String value) {
    if (filter.value == value) return;
    filter.value = value;
    recipients.clear();
    loadRecipients();
  }

  /// follow a run in progress: totals, bar and list every 5 s
  void _followLive() {
    final sending =
        delivery.value?.sending ?? (campaign.value?.isLive ?? false);
    if (sending && _live == null) {
      _live = Timer.periodic(const Duration(seconds: 5), (_) {
        loadCampaign();
        loadDelivery();
        loadRecipients();
      });
    } else if (!sending) {
      _live?.cancel();
      _live = null;
    }
  }

  /// Failed (not bounced / invalid) + unsent go out again.
  /// People who already got it never get it twice.
  Future<void> retry() async {
    if (isRetrying.value) return;
    isRetrying.value = true;
    try {
      final n = await EmailMarketingService.retry(hid, campaignId);
      AppSnackbar.success(
        'Sending again',
        message: 'To $n recipient${n == 1 ? '' : 's'}.',
      );
      await refreshAll();
    } catch (e) {
      AppSnackbar.error(
        "Couldn't send again",
        message: EmailMarketingService.errorText(e, 'Please try later.'),
      );
      loadDelivery();
    } finally {
      isRetrying.value = false;
    }
  }
}
