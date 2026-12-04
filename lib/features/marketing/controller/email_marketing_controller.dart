// ============================================================
// EMAIL MARKETING CONTROLLER  (web: components/Email/SentEmailsPanel.jsx,
// CampaignsList.jsx)
// Every campaign of the hotel in one go, so totals and filters cover all.
// While one is still sending the list refreshes every 5 s.
// ============================================================

import 'dart:async';

import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';

import '../models/email_models.dart';
import '../models/email_undo.dart';
import '../services/email_marketing_service.dart';

/// The selected hotel, shared by every email controller
mixin EmailHotel on GetxController {
  DashboardController get dashboard => Get.find<DashboardController>();
  String get hid => dashboard.selectedHotelId.value;
  String get hotelName =>
      dashboard.user.value?.profile.hotelName ?? 'Your hotel';

  /// marketing email (Settings > Profile) when set, else the hotel email
  String get defaultFrom {
    final p = dashboard.user.value?.profile;
    if (p == null) return '';
    return p.marketingEmail.isNotEmpty ? p.marketingEmail : p.hotelEmail;
  }
}

class EmailMarketingController extends GetxController with EmailHotel {
  // ============================================================
  // STATE
  // ============================================================

  final campaigns = <EmailCampaign>[].obs;
  final isLoading = true.obs;
  final isRefreshing = false.obs;
  final error = RxnString();

  /// 'all' or a campaign status
  final statusFilter = 'all'.obs;
  final search = ''.obs;

  /// Sent / Leads / Templates
  final tab = 0.obs;

  /// "Sending from reservas@..." under the title
  final mailbox = Rxn<SenderMailbox>();

  /// verified Amazon SES sender: it goes first (gian sendCampaignMail)
  final amazon = Rxn<SesSender>();

  Timer? _live;
  Worker? _hotelWorker;
  int _loadId = 0;

  @override
  void onInit() {
    super.onInit();
    load();
    loadMailbox();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) {
      campaigns.clear();
      statusFilter.value = 'all';
      load();
      loadMailbox();
    });
  }

  @override
  void onClose() {
    _live?.cancel();
    _hotelWorker?.dispose();
    super.onClose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> load({bool quiet = false}) async {
    final id = ++_loadId;
    if (quiet) {
      isRefreshing.value = true;
    } else {
      isLoading.value = campaigns.isEmpty;
    }
    try {
      final list = await EmailMarketingService.getCampaigns(hid);
      if (id != _loadId) return;
      list.sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
      campaigns.assignAll(list);
      error.value = null;
    } catch (e) {
      if (id != _loadId) return;
      if (!quiet || campaigns.isEmpty) {
        error.value = EmailMarketingService.errorText(
          e,
          "Couldn't load the emails you sent.",
        );
      }
    } finally {
      if (id == _loadId) {
        isLoading.value = false;
        isRefreshing.value = false;
        _followLive();
      }
    }
  }

  Future<void> loadMailbox() async {
    try {
      final res = await EmailMarketingService.getMailbox(hid);
      mailbox.value = res.mailbox;
      amazon.value = res.ses?.verified == true ? res.ses : null;
    } catch (_) {
      mailbox.value = null; // older server / none: sent via Eazotel
      amazon.value = null;
    }
  }

  /// keep the numbers moving while something is still being sent
  void _followLive() {
    final live = campaigns.any((c) => c.isLive);
    if (live && _live == null) {
      _live = Timer.periodic(
        const Duration(seconds: 5),
        (_) => load(quiet: true),
      );
    } else if (!live) {
      _live?.cancel();
      _live = null;
    }
  }

  bool get isLive => campaigns.any((c) => c.isLive);

  // ============================================================
  // UNDO SEND (web UndoSendBar + announceUndone)
  // ============================================================

  /// the email just sent, waiting to start: the bar at the bottom
  final queued = Rxn<QueuedEmail>();

  /// an undone email to open again in compose (the screen opens it)
  final reopened = Rxn<EmailRestore>();

  void reopen(EmailRestore restore, String campaignId) {
    if (queued.value?.campaignId == campaignId) queued.value = null;
    campaigns.removeWhere((c) => c.id == campaignId);
    reopened.value = restore;
    load(quiet: true);
  }

  // ============================================================
  // FILTERS + TOTALS
  // ============================================================

  /// one chip per status the campaigns actually have, with its count
  List<(String, int)> get statusCounts {
    final counts = <String, int>{};
    for (final c in campaigns) {
      counts[c.status] = (counts[c.status] ?? 0) + 1;
    }
    return [
      ('all', campaigns.length),
      ...counts.entries.map((e) => (e.key, e.value)),
    ];
  }

  List<EmailCampaign> get visible {
    final term = search.value.trim().toLowerCase();
    return campaigns.where((c) {
      if (statusFilter.value != 'all' && c.status != statusFilter.value) {
        return false;
      }
      return term.isEmpty ||
          c.subject.toLowerCase().contains(term) ||
          c.name.toLowerCase().contains(term);
    }).toList();
  }

  ({int sent, int opened, int clicked}) get totals {
    var sent = 0, opened = 0, clicked = 0;
    for (final c in campaigns) {
      sent += c.stats.sent;
      opened += c.stats.opened;
      clicked += c.stats.clicked;
    }
    return (sent: sent, opened: opened, clicked: clicked);
  }
}

/// share of [part] in [whole] as a whole percentage
int percent(int part, int whole) =>
    whole > 0 ? ((part / whole) * 100).round() : 0;
