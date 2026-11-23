// ============================================================
// NOTIFICATION CONTROLLER (notification centre, same as the web bell)
//
//   1. WhatsApp starts as soon as the app opens: WhatsappController + socket
//      Hotel changed -> close the old one, start the new hotel's
//   2. List + unread count from the server (gian /api/v1/notifications):
//      leads, WhatsApp, missed calls, follow-ups ... kept for every device
//   3. Live on the same socket: NOTIFICATION_SUBSCRIBE {token, hid} on every
//      connect, then NOTIFICATION_NEW (new / grouped one moves on top) and
//      NOTIFICATION_READ (read on another device)
//   4. Tap -> marked read, the lead / chat / calls open (PushRouter)
//   5. A chat is opened -> its notifications become read
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/notifications/models/server_notification.dart';
import 'package:eazotel/features/notifications/services/notifications_api_service.dart';
import 'package:eazotel/features/notifications/services/push_router.dart';
import 'package:eazotel/features/notifications/services/push_service.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_socket_services.dart';
import 'package:eazotel/theme_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationController extends GetxController {
  static const String _soundKey = 'app_notifications_sound';

  /// The currently selected hotel
  final RxString currentHid = ''.obs;

  Worker? _hotelWorker;
  Worker? _openChatWorker;

  late final DashboardController _dashboard;

  // ============================================================
  // STATE
  // ============================================================

  final items = <ServerNotification>[].obs;

  /// 'all' | 'unread'
  final status = 'all'.obs;

  /// '' = everything, else lead / whatsapp / call / booking / system
  final category = ''.obs;

  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final error = RxnString();
  final hasMore = false.obs;
  String? _cursor;

  /// Load that is still running for an old filter / hotel is ignored
  int _loadId = 0;

  final unreadTotal = 0.obs;
  final unreadByCategory = <String, int>{}.obs;

  /// Bell count
  int get unreadCount => unreadTotal.value;

  // ============================================================
  // LIFECYCLE
  // ============================================================

  @override
  void onInit() {
    super.onInit();

    _dashboard = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());

    _loadSoundSetting();

    WhatsappSocketService.addListener(_onSocket);
    WhatsappSocketService.addOnConnected(_subscribe);

    // The hotel id comes later (getUser) and can also change
    _hotelWorker = ever<String>(_dashboard.selectedHotelId, _onHotel);
    _onHotel(_dashboard.selectedHotelId.value);
  }

  @override
  void onClose() {
    _hotelWorker?.dispose();
    _openChatWorker?.dispose();
    WhatsappSocketService.removeListener(_onSocket);
    WhatsappSocketService.removeOnConnected(_subscribe);
    super.onClose();
  }

  void _onHotel(String rawHid) {
    final hid = rawHid.trim();

    // The hotel has not arrived yet (or was never saved)
    if (hid.isEmpty || hid == 'null') return;

    final changed = hid != currentHid.value;
    currentHid.value = hid;
    _startWhatsapp(hid);

    if (changed) {
      items.clear();
      load();
      refreshCount();
      _subscribe();
    }
  }

  // ============================================================
  // 1. WHATSAPP + SOCKET (as soon as the app opens)
  // ============================================================

  void _startWhatsapp(String hid) {
    if (Get.isRegistered<WhatsappController>()) {
      final current = Get.find<WhatsappController>();

      // Same hotel: just add it
      if (current.hid == hid) {
        _attach(current);
        return;
      }

      // Hotel changed: close the old controller + socket
      Get.delete<WhatsappController>(force: true);
    }

    // New controller: conversations + socket start right away (in onInit)
    final whatsapp = Get.put(WhatsappController(hid: hid), permanent: true);
    _attach(whatsapp);
  }

  void _attach(WhatsappController whatsapp) {
    // A chat was opened -> its notifications are read, its push goes away
    _openChatWorker?.dispose();
    _openChatWorker = ever<String>(whatsapp.currentConversationId, (id) {
      if (id.isNotEmpty) {
        markConversationRead(id);
        PushService.clearChat(id);
      }
    });
  }

  // ============================================================
  // 2. LIST + COUNT
  // ============================================================

  Future<void> load() async {
    final hid = currentHid.value;
    if (hid.isEmpty) return;
    final loadId = ++_loadId;

    isLoading.value = true;
    error.value = null;
    try {
      final page = await NotificationsApiService.list(
        hid: hid,
        status: status.value,
        category: category.value,
      );
      if (loadId != _loadId) return;
      items.assignAll(page.items);
      _cursor = page.nextCursor;
      hasMore.value = page.hasMore;
    } catch (e) {
      if (loadId != _loadId) return;
      debugPrint('NOTIFICATIONS LOAD ERROR: $e');
      error.value = 'Could not load notifications';
    } finally {
      if (loadId == _loadId) isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || !hasMore.value || isLoadingMore.value) return;
    final loadId = _loadId;

    isLoadingMore.value = true;
    try {
      final page = await NotificationsApiService.list(
        hid: currentHid.value,
        status: status.value,
        category: category.value,
        cursor: cursor,
      );
      if (loadId != _loadId) return;
      final seen = items.map((n) => n.id).toSet();
      items.addAll(page.items.where((n) => !seen.contains(n.id)));
      _cursor = page.nextCursor;
      hasMore.value = page.hasMore;
    } catch (e) {
      debugPrint('NOTIFICATIONS MORE ERROR: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> refreshCount() async {
    final hid = currentHid.value;
    if (hid.isEmpty) return;
    try {
      final counts = await NotificationsApiService.unreadCount(hid);
      if (hid != currentHid.value) return;
      unreadTotal.value = counts.total;
      unreadByCategory.assignAll(counts.byCategory);
    } catch (e) {
      debugPrint('NOTIFICATIONS COUNT ERROR: $e');
    }
  }

  Future<void> refreshAll() async {
    await Future.wait([load(), refreshCount()]);
  }

  void setStatus(String value) {
    if (status.value == value) return;
    status.value = value;
    load();
  }

  void setCategory(String value) {
    if (category.value == value) return;
    category.value = value;
    load();
  }

  // ============================================================
  // 3. LIVE (socket)
  // ============================================================

  Future<void> _subscribe() async {
    final hid = currentHid.value;
    if (hid.isEmpty || !WhatsappSocketService.isConnected) return;
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) return;
    WhatsappSocketService.send({
      'event': 'NOTIFICATION_SUBSCRIBE',
      'data': {'token': token, 'hid': hid},
    });
  }

  void _onSocket(Map<String, dynamic> message) {
    final data = message['data'];
    if (data is! Map) return;

    switch (message['event']) {
      case 'NOTIFICATION_NEW':
        final raw = data['notification'];
        if (raw is! Map) return;
        _receive(
          ServerNotification.fromJson(Map<String, dynamic>.from(raw)),
          int.tryParse('${data['unreadCount'] ?? ''}'),
        );
      case 'NOTIFICATION_READ':
        final ids = data['ids'];
        for (final n in items) {
          if (ids == 'all' || (ids is List && ids.contains(n.id))) {
            n.isRead = true;
          }
        }
        items.refresh();
        final count = int.tryParse('${data['unreadCount'] ?? ''}');
        if (count != null) unreadTotal.value = count;
        refreshCount();
    }
  }

  /// A WhatsApp event without data.unreadCount comes from a server on the old
  /// code: its title has the 24 h message count, not the unread one. The list
  /// API gives that row with the chat's real count.
  Future<void> _receive(ServerNotification n, int? unread) async {
    if (n.hid != null && n.hid != currentHid.value) return;

    var row = n;
    if (n.category == 'whatsapp' && n.data['unreadCount'] == null) {
      try {
        final page = await NotificationsApiService.list(
          hid: currentHid.value,
          category: 'whatsapp',
          limit: 5,
        );
        row = page.items.firstWhereOrNull((x) => x.id == n.id) ?? n;
      } catch (e) {
        debugPrint('NOTIFICATION REAL COUNT ERROR: $e');
      }
    }
    _onNew(row, unread);
  }

  void _onNew(ServerNotification n, int? unread) {
    final fits =
        (category.value.isEmpty || category.value == n.category) &&
        (status.value != 'unread' || !n.isRead);
    if (fits) {
      items.removeWhere((x) => x.id == n.id);
      items.insert(0, n);
    }
    if (unread != null) unreadTotal.value = unread;
    refreshCount();

    // Push is the alert now. Show the in-app banner + sound only as a
    // fallback when push isn't configured at all (so no double with the
    // system push). Never for the chat that is open on screen.
    final openChat = Get.isRegistered<WhatsappController>()
        ? Get.find<WhatsappController>().currentConversationId.value
        : '';
    if (!PushService.pushConfigured &&
        !(n.category == 'whatsapp' && n.entityId == openChat)) {
      _showBanner(n);
      _playSound();
    }
  }

  // ============================================================
  // 4. TAP / READ / REMOVE (optimistic, rolled back on error)
  // ============================================================

  void open(ServerNotification n) {
    if (!n.isRead) markRead(n);
    PushRouter.open({
      'category': n.category,
      'entityId': n.entityId ?? '',
      'hid': n.hid ?? currentHid.value,
      'phone': n.actorPhone ?? '',
    });
  }

  Future<void> markRead(ServerNotification n) => _setRead([n], true);

  Future<void> toggleRead(ServerNotification n) => _setRead([n], !n.isRead);

  Future<void> _setRead(List<ServerNotification> list, bool read) async {
    final changed = list.where((n) => n.isRead != read).toList();
    if (changed.isEmpty) return;

    for (final n in changed) {
      n.isRead = read;
    }
    items.refresh();
    unreadTotal.value = (unreadTotal.value + (read ? -1 : 1) * changed.length)
        .clamp(0, 1 << 30);

    try {
      if (read) {
        await NotificationsApiService.markRead(
          currentHid.value,
          changed.map((n) => n.id).toList(),
        );
      } else {
        await NotificationsApiService.markUnread(
          currentHid.value,
          changed.first.id,
        );
      }
      refreshCount();
    } catch (e) {
      for (final n in changed) {
        n.isRead = !read;
      }
      items.refresh();
      refreshCount();
      AppSnackbar.error('Could not update', message: 'Please try again.');
    }
  }

  Future<void> markAllRead() async {
    final before = items.where((n) => !n.isRead).toList();
    final oldTotal = unreadTotal.value;
    for (final n in before) {
      n.isRead = true;
    }
    items.refresh();
    unreadTotal.value = category.value.isEmpty
        ? 0
        : (oldTotal - (unreadByCategory[category.value] ?? 0)).clamp(
            0,
            oldTotal,
          );

    try {
      await NotificationsApiService.markAllRead(
        currentHid.value,
        category: category.value,
      );
      if (status.value == 'unread') items.clear();
      refreshCount();
    } catch (e) {
      for (final n in before) {
        n.isRead = false;
      }
      items.refresh();
      unreadTotal.value = oldTotal;
      AppSnackbar.error(
        'Could not mark all read',
        message: 'Please try again.',
      );
    }
  }

  Future<void> remove(ServerNotification n) async {
    final index = items.indexOf(n);
    if (index == -1) return;
    items.removeAt(index);
    if (!n.isRead) {
      unreadTotal.value = (unreadTotal.value - 1).clamp(0, 1 << 30);
    }

    try {
      await NotificationsApiService.remove(currentHid.value, [n.id]);
      refreshCount();
    } catch (e) {
      items.insert(index.clamp(0, items.length), n);
      refreshCount();
      AppSnackbar.error('Could not remove', message: 'Please try again.');
    }
  }

  /// A WhatsApp chat was opened -> its notifications are read
  void markConversationRead(String conversationId) {
    final list = items
        .where(
          (n) =>
              n.category == 'whatsapp' &&
              n.entityId == conversationId &&
              !n.isRead,
        )
        .toList();
    if (list.isNotEmpty) _setRead(list, true);
  }

  // ============================================================
  // SOUND (in-app alert when this phone has no push)
  // ============================================================

  /// On / off on the notifications page, remembered on the phone
  final RxBool soundOn = true.obs;

  final FlutterRingtonePlayer _ringtone = FlutterRingtonePlayer();
  DateTime? _lastSoundAt;

  Future<void> _playSound() async {
    if (!soundOn.value) return;

    // Does not ring again and again when many arrive together
    final now = DateTime.now();
    if (_lastSoundAt != null &&
        now.difference(_lastSoundAt!) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastSoundAt = now;

    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        await _ringtone.playNotification(looping: false, asAlarm: false);
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (e) {
      debugPrint('NOTIFICATION SOUND ERROR: $e');
    }
  }

  Future<void> toggleSound() async {
    soundOn.value = !soundOn.value;

    if (soundOn.value) {
      _lastSoundAt = null;
      _playSound();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundKey, soundOn.value);
    } catch (e) {
      debugPrint('NOTIFICATION SOUND SAVE ERROR: $e');
    }
  }

  Future<void> _loadSoundSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      soundOn.value = prefs.getBool(_soundKey) ?? true;
    } catch (_) {}
  }

  // ============================================================
  // BANNER (a small one on top of the app)
  // ============================================================

  /// App theme without a BuildContext (ThemeController, else the phone's)
  bool _isDarkTheme() {
    final mode = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>().themeMode.value
        : ThemeMode.system;
    if (mode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return mode == ThemeMode.dark;
  }

  void _showBanner(ServerNotification n) {
    if (Get.context == null) return;

    // Not WaPalette(Get.context): Theme.of from a socket callback (outside a
    // build) made the root navigator depend on Theme -> framework assertions.
    final p = WaPalette.fromDark(_isDarkTheme());

    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();

    Get.showSnackbar(
      GetSnackBar(
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        borderRadius: 16,
        backgroundColor: p.card,
        borderColor: p.border,
        boxShadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? .4 : .12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        maxWidth: 520,
        icon: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: WaAvatar(name: n.actorName ?? n.title, size: 38),
        ),
        titleText: Text(
          n.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: p.text,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        messageText: Text(
          n.body,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.subText, fontSize: 13),
        ),
        onTap: (_) {
          Get.closeCurrentSnackbar();
          open(n);
        },
      ),
    );
  }
}
