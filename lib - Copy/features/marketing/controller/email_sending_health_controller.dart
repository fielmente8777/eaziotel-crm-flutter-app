// ============================================================
// SENDING HEALTH CONTROLLER  (web: components/Email/EmailQuotaPanel.jsx)
// What the mail server answered for this hotel's emails, live.
//  - refreshes every 10 s while a campaign goes out, else every 30 s
//  - replies: first 50 come with the page, older ones 50 at a time on scroll;
//    once older pages are open the top 50 stay as they were (no jumping)
// ============================================================

import 'dart:async';

import 'package:get/get.dart';

import '../models/email_quota_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailSendingHealthController extends GetxController with EmailHotel {
  final quota = Rxn<EmailQuota>();
  final isLoading = true.obs;
  final error = RxnString();

  /// top 50 kept as they were while older pages are open
  final frozen = Rxn<List<QuotaReply>>();
  final older = <QuotaReply>[].obs;
  final isLoadingMore = false.obs;
  final moreFailed = false.obs;
  String? _cursor;
  String _source = 'event';

  Timer? _timer;
  Worker? _hotelWorker;
  int _loadId = 0;

  List<QuotaReply> get replies => [
    ...(frozen.value ?? quota.value?.replies ?? const []),
    ...older,
  ];

  bool get hasMore => _cursor != null;

  /// newer replies came in while the person reads older ones
  bool get hasNewer {
    final top = frozen.value;
    final now = quota.value?.replies ?? const [];
    return top != null && now.isNotEmpty && now.first.key != top.first.key;
  }

  @override
  void onInit() {
    super.onInit();
    load();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) {
      showNewest();
      quota.value = null;
      isLoading.value = true;
      load();
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    _hotelWorker?.dispose();
    super.onClose();
  }

  Future<void> load() async {
    final id = ++_loadId;
    try {
      final q = await EmailMarketingService.getQuota(hid);
      if (id != _loadId) return;
      quota.value = q;
      error.value = null;
      if (q.repliesSource != _source) {
        _source = q.repliesSource;
        showNewest();
      }
      if (frozen.value == null) _cursor = q.repliesNextBefore;
    } catch (e) {
      if (id != _loadId) return;
      error.value = EmailMarketingService.errorText(
        e,
        quota.value == null
            ? "Couldn't load the mail server's replies."
            : 'Refresh failed. Showing the last update.',
      );
    } finally {
      if (id == _loadId) isLoading.value = false;
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    final live = quota.value?.live.isNotEmpty ?? false;
    _timer = Timer(Duration(seconds: live ? 10 : 30), load);
  }

  int get refreshSeconds => (quota.value?.live.isNotEmpty ?? false) ? 10 : 30;

  /// next 50 older replies (called near the end of the list)
  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || isLoadingMore.value || moreFailed.value) return;
    isLoadingMore.value = true;
    try {
      final page = await EmailMarketingService.getQuotaReplies(
        hid,
        before: cursor,
        source: _source,
      );
      frozen.value ??= List.of(quota.value?.replies ?? const []);
      final seen = replies.map((r) => r.key).toSet();
      older.addAll(page.items.where((r) => !seen.contains(r.key)));
      _cursor = page.nextBefore;
    } catch (_) {
      moreFailed.value = true;
    } finally {
      isLoadingMore.value = false;
    }
  }

  void retryMore() {
    moreFailed.value = false;
    loadMore();
  }

  /// back to the latest 50
  void showNewest() {
    frozen.value = null;
    older.clear();
    moreFailed.value = false;
    _cursor = quota.value?.repliesNextBefore;
  }
}
