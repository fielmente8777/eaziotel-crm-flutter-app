// ============================================================
// GOOGLE REVIEWS CONTROLLER (web: pages/Gmb/Review.jsx)
// Listings -> reviews of one listing (filter + paging) -> AI reply + post.
// Listings belong to the login, not to a hotel, so a hotel change reloads
// nothing (same as web). Late answers are dropped.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/google_review_models.dart';
import '../services/google_reviews_service.dart';

class GoogleReviewsController extends GetxController
    with WidgetsBindingObserver {
  final DashboardController dashboard = Get.find<DashboardController>();

  final locations = <GbpLocation>[].obs;
  final selectedLocationId = ''.obs;
  final isLoading = true.obs;
  final hasError = false.obs;

  final reviews = <GbpReview>[].obs;
  final filter = 'unreplied'.obs;
  final isLoadingReviews = false.obs;
  final isLoadingMore = false.obs;
  final hasReviewsError = false.obs;
  final unrepliedCount = RxnInt();

  final isSyncing = false.obs;
  final isConnecting = false.obs;

  final autopilot = Rxn<GbpAutopilot>();
  final hasAutopilotError = false.obs;

  /// Replies typed but not posted, so closing the sheet does not lose them
  final Map<String, String> _drafts = {};

  int _page = 1;
  int _totalPages = 1;
  int _request = 0;
  int _autopilotRequest = 0;
  bool _waitingForBrowser = false;

  GbpLocation? get location {
    for (final item in locations) {
      if (item.locationId == selectedLocationId.value) return item;
    }
    return locations.isEmpty ? null : locations.first;
  }

  bool get hasMore => _page < _totalPages;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  /// Back from the Google sign-in page: bring in the new listings
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_waitingForBrowser) return;
    _waitingForBrowser = false;
    _afterConnect();
  }

  Future<void> _afterConnect() async {
    isLoading.value = true;
    try {
      await GoogleReviewsService.syncLocations();
    } catch (_) {
      // not connected, or the sign-in was closed: the list decides what shows
    }
    await load();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> load() async {
    isLoading.value = true;
    hasError.value = false;
    try {
      final list = await GoogleReviewsService.getLocations();
      locations.assignAll(list);
      selectedLocationId.value = location?.locationId ?? '';
      isLoading.value = false;
      if (list.isNotEmpty) await _reloadReviews();
    } catch (_) {
      locations.clear();
      hasError.value = true;
      isLoading.value = false;
    }
  }

  Future<void> _reloadReviews() async {
    final locationId = selectedLocationId.value;
    if (locationId.isEmpty) return;

    final request = ++_request;
    final selected = filter.value;
    isLoadingReviews.value = true;
    hasReviewsError.value = false;
    isLoadingMore.value = false;
    _refreshUnreplied(locationId);

    try {
      final result = await GoogleReviewsService.getReviews(
        locationId: locationId,
        filter: selected,
        page: 1,
      );
      if (request != _request) return;
      _page = 1;
      _totalPages = result.totalPages;
      reviews.assignAll(result.reviews);
    } catch (_) {
      if (request != _request) return;
      reviews.clear();
      hasReviewsError.value = true;
    } finally {
      if (request == _request) isLoadingReviews.value = false;
    }
  }

  Future<void> retryReviews() => _reloadReviews();

  Future<void> _refreshUnreplied(String locationId) async {
    try {
      final result = await GoogleReviewsService.getReviews(
        locationId: locationId,
        filter: 'unreplied',
        page: 1,
        limit: 1,
      );
      if (locationId == selectedLocationId.value) {
        unrepliedCount.value = result.total;
      }
    } catch (_) {
      // the count stays as it was; the list shows its own error
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore.value || isLoadingReviews.value) return;

    final request = _request;
    isLoadingMore.value = true;
    try {
      final result = await GoogleReviewsService.getReviews(
        locationId: selectedLocationId.value,
        filter: filter.value,
        page: _page + 1,
      );
      if (request != _request) return;
      _page += 1;
      _totalPages = result.totalPages;
      reviews.addAll(result.reviews);
    } catch (_) {
      if (request == _request) {
        AppSnackbar.error('Could not load more reviews');
      }
    } finally {
      if (request == _request) isLoadingMore.value = false;
    }
  }

  void pickFilter(String value) {
    if (filter.value == value) return;
    filter.value = value;
    _reloadReviews();
  }

  void pickLocation(String locationId) {
    if (selectedLocationId.value == locationId) return;
    selectedLocationId.value = locationId;
    unrepliedCount.value = null;
    autopilot.value = null;
    _reloadReviews();
  }

  // ============================================================
  // SYNC + CONNECT
  // ============================================================

  Future<void> syncReviews() async {
    final locationId = selectedLocationId.value;
    if (locationId.isEmpty || isSyncing.value) return;

    isSyncing.value = true;
    try {
      await GoogleReviewsService.syncReviews(locationId);
      await load();
      AppSnackbar.success('Reviews are up to date');
    } catch (_) {
      AppSnackbar.error('Could not sync reviews');
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> connect() async {
    final ndid = dashboard.user.value?.profile.ndid ?? '';
    if (ndid.isEmpty || isConnecting.value) return;

    isConnecting.value = true;
    try {
      final url = await GoogleReviewsService.getConnectUrl(ndid);
      _waitingForBrowser =
          url.isNotEmpty &&
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!_waitingForBrowser) AppSnackbar.error('Unable to open Google');
    } catch (_) {
      AppSnackbar.error('Unable to start Google sign-in');
    } finally {
      isConnecting.value = false;
    }
  }

  // ============================================================
  // REPLY
  // ============================================================

  String draftFor(GbpReview review) =>
      _drafts[review.reviewId] ?? review.aiReplyDraft;

  void keepDraft(GbpReview review, String text) =>
      _drafts[review.reviewId] = text;

  /// Null when it failed (the message is already shown)
  Future<String?> writeWithAi(GbpReview review) async {
    try {
      final text = await GoogleReviewsService.generateReply(review.reviewId);
      if (text.isEmpty) {
        AppSnackbar.error('Could not write a reply');
        return null;
      }
      _drafts[review.reviewId] = text;
      _replace(review.reviewId, (current) => current.withDraft(text));
      return text;
    } catch (_) {
      AppSnackbar.error('Could not write a reply');
      return null;
    }
  }

  /// true = posted (the sheet closes)
  Future<bool> postReply(GbpReview review, String text) async {
    final reply = text.trim();
    if (reply.isEmpty) return false;

    try {
      await GoogleReviewsService.postReply(review.reviewId, reply);
    } catch (_) {
      AppSnackbar.error(
        'Could not post the reply',
        message: 'Please try again.',
      );
      return false;
    }

    _drafts.remove(review.reviewId);
    if (filter.value == 'unreplied') {
      reviews.removeWhere((item) => item.reviewId == review.reviewId);
    } else {
      _replace(review.reviewId, (current) => current.withReply(reply));
    }
    _refreshUnreplied(selectedLocationId.value);
    AppSnackbar.success('Reply posted on Google');
    return true;
  }

  void _replace(String reviewId, GbpReview Function(GbpReview) change) {
    final index = reviews.indexWhere((item) => item.reviewId == reviewId);
    if (index != -1) reviews[index] = change(reviews[index]);
  }

  // ============================================================
  // AUTOPILOT
  // ============================================================

  Future<void> loadAutopilot() async {
    final locationId = selectedLocationId.value;
    if (locationId.isEmpty) return;

    final request = ++_autopilotRequest;
    hasAutopilotError.value = false;
    autopilot.value = null;
    try {
      final config = await GoogleReviewsService.getAutopilot(locationId);
      if (request == _autopilotRequest) autopilot.value = config;
    } catch (_) {
      if (request == _autopilotRequest) hasAutopilotError.value = true;
    }
  }

  /// Shows the change at once, goes back if the save fails
  Future<bool> saveAutopilot(Map<String, dynamic> changes) async {
    final locationId = selectedLocationId.value;
    final before = autopilot.value;
    if (locationId.isEmpty || before == null) return false;

    final request = ++_autopilotRequest;
    autopilot.value = before.merged(changes);
    try {
      final saved = await GoogleReviewsService.updateAutopilot(
        locationId,
        changes,
      );
      if (request == _autopilotRequest) autopilot.value = saved;
      return true;
    } catch (_) {
      if (request == _autopilotRequest) autopilot.value = before;
      AppSnackbar.error('Could not save the setting');
      return false;
    }
  }
}
