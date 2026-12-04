// ============================================================
// PUSH SERVICE (FCM)
//
// FCM = Firebase Cloud Messaging, Google's free service that delivers
// notifications to phones. For now we send them from the Firebase console:
//   one phone -> its token (printed in logs)
//   everyone  -> topic "all_users"
// App closed: Android shows it. App open: we show it (local notification).
//
// Words used below:
//   token   - unique address of one phone (like a phone number for FCM)
//   topic   - a group name; a message to the topic reaches every phone in it
//   channel - Android's category for notifications (see _channels)
//   payload - extra hidden data that travels with a notification (e.g. a url)
// ============================================================

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/core/viewer/viewer_session.dart';
import 'package:eazotel/features/notifications/services/push_notification_ui.dart';
import 'package:eazotel/features/notifications/services/push_router.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/services/markConversationAsRead.dart';
import 'package:eazotel/features/whatsapp/services/whatsappMessegSand.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Runs when a push comes while the app is closed or in the background.
/// Server pushes are data-only, so we draw them here (lead / WhatsApp
/// style); console pushes Android shows by itself.
/// Registered in main.dart (onBackgroundMessage).
/// Must stay outside the class with vm:entry-point, otherwise the release
/// build removes it.
/// Reply / Mark as read tapped on a notification while the app is closed.
/// Runs in a background isolate, so plugins are registered first.
@pragma('vm:entry-point')
Future<void> pushActionInBackground(NotificationResponse r) async {
  DartPluginRegistrant.ensureInitialized();
  await PushService.handleAction(r);
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
    await PushService.showInBackground(message);
  } catch (e) {
    debugPrint('PUSH: background show failed: $e');
  }
}

class PushService {
  PushService._();

  /// Group name every phone joins.
  /// Console message to this topic = goes to all users.
  static const broadcastTopic = ' ';

  /// "Local" notification = shown by the app itself, not by Firebase.
  /// Needed only when the app is open on screen (Firebase doesn't show
  /// it then). Comes from the flutter_local_notifications package.
  static final _local = FlutterLocalNotificationsPlugin();

  /// So start() runs only once
  static bool _started = false;

  /// This phone is saved on the server, so new WhatsApp messages come as
  /// system notifications. The in-app banner then stays quiet (no double).
  static bool pushReady = false;

  /// Remembers across restarts that this phone was registered, so pushReady
  /// starts true on the next launch instead of waiting for this run to
  /// re-register (that gap used to show a message twice: push + banner).
  static const _pushReadyKey = 'push_ready';

  /// Push is set up on this build (Firebase is configured). The server push
  /// is then the only alert; the in-app banner stays quiet, even in the
  /// seconds before this run registers or when getToken() is briefly failing
  /// (the phone may still be registered from before and receive the push).
  static bool get pushConfigured => !kIsWeb && Firebase.apps.isNotEmpty;

  /// Channels = categories of notifications. Since Android 8 every
  /// notification must belong to one, or Android won't show it.
  /// Each one is a separate switch in phone Settings > Apps > eazotel >
  /// Notifications (like WhatsApp's "Messages", "Groups", "Calls"), so the
  /// user can turn off e.g. offers and still get leads.
  /// A push picks its channel by id: console > Additional options >
  /// "Android Notification Channel" (e.g. eazotel_leads).
  /// high = pops up on top with sound; default = only in the status bar.
  /// Importance can't be changed from code once the channel exists on a
  /// phone (only the user can change it in settings), so pick it right.
  static const _channels = [
    AndroidNotificationChannel(
      'eazotel_whatsapp',
      'WhatsApp messages',
      description: 'New messages from guests',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'eazotel_leads',
      'New leads',
      description: 'A new enquiry came in',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'eazotel_reminders',
      'Follow-up reminders',
      description: 'Time to follow up a lead',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'eazotel_calls',
      'Missed calls',
      description: 'Calls nobody answered',
      importance: Importance.high,
    ),
    // quiet: only in the status bar, no pop-up
    AndroidNotificationChannel(
      'eazotel_offers',
      'Offers and updates',
      description: 'Offers and news from Eazotel',
    ),
    // pushes that name no channel land here (same id in AndroidManifest.xml)
    AndroidNotificationChannel(
      'eazotel_general',
      'Eazotel',
      description: 'Other notifications from Eazotel',
      importance: Importance.high,
    ),
  ];

  /// Channel of a push: the one set in the console, else by custom data
  /// "type" (whatsapp / lead / followup / call / offer), else general.
  static AndroidNotificationChannel _channelFor(RemoteMessage message) {
    final byType = switch (message.data['type']?.toString()) {
      'whatsapp' => 'eazotel_whatsapp',
      'lead' => 'eazotel_leads',
      'followup' => 'eazotel_reminders',
      'call' => 'eazotel_calls',
      'offer' => 'eazotel_offers',
      _ => null,
    };
    final id = message.notification?.android?.channelId ?? byType;
    return _channels.firstWhere(
      (c) => c.id == id,
      orElse: () => _channels.last,
    );
  }

  /// Called once from main.dart when the app opens.
  /// Connects Firebase, asks permission, prints the token, joins
  /// "all_users" and starts listening for pushes and taps.
  static Future<void> start() async {
    if (_started || kIsWeb) return;
    _started = true;

    // Connect to Firebase (reads android/app/google-services.json).
    // No file -> notifications stay off, the app still works.
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('PUSH: off (Firebase not configured): $e');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;

      // Registered on a past run -> treat push as ready at once so the in-app
      // banner stays quiet in the first seconds before this run re-registers.
      // Skip in owner switch-account mode (it never registers this phone).
      try {
        final prefs = await SharedPreferences.getInstance();
        final ownerMode = await TokenStorage.getOwnerAccessToken() != null;
        if (!ownerMode && (prefs.getBool(_pushReadyKey) ?? false)) {
          pushReady = true;
        }
      } catch (_) {}

      // Listeners first: everything below waits on the network or the user,
      // and a push must not be missed because of that.
      // FCM gave this phone a new token -> tell the server again
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((_) => _saveDevice());
      // Push came while the app is open -> show it ourselves
      FirebaseMessaging.onMessage.listen(
        (m) => _showForeground(m, appOpen: true),
      );
      // User tapped a push while the app was in the background
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _open(m.data));

      // "Allow notifications?" popup (Android 13+, iOS).
      // If the user says no, nothing shows on this phone.
      // alert = show it, badge = count on the app icon, sound = play sound
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('PUSH: permission ${settings.authorizationStatus.name}');

      // Setup to draw pushes ourselves + register all channels.
      // _onTap = user tapped one of those (or its Call / Reply button).
      await _initLocal(onTap: _onTap);
      // App was opened by tapping one of our notifications
      final launch = await _local.getNotificationAppLaunchDetails();
      final launchTap = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && launchTap != null) {
        _onTap(launchTap);
      }
      // iPhone: show the banner even when the app is open
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // This phone's token = its unique address in FCM. It changes only
      // when the app is reinstalled or data is cleared.
      // Copy it from the logs into the console -> "Send test message"
      // to send to this phone only.
      // getToken is deprecated but the console still needs this token
      // (register() gives an installation id instead).
      // ignore: deprecated_member_use
      debugPrint('PUSH: FCM token = ${await messaging.getToken()}');

      // Join the "all users" group. A console message with
      // Target > Topic > all_users then reaches this phone and every other
      // phone that joined, no tokens needed.
      // Not awaited: with no Google connection this never finishes.
      unawaited(
        messaging
            .subscribeToTopic(broadcastTopic)
            .then((_) => debugPrint('PUSH: subscribed to "$broadcastTopic"'))
            .catchError((Object e) => debugPrint('PUSH: topic error: $e')),
      );

      // User tapped a push while the app was closed (app opened from it)
      final initial = await messaging.getInitialMessage();
      if (initial != null) _open(initial.data);
    } catch (e) {
      debugPrint('PUSH: start error: $e');
    }
  }

  // ============================================================
  // SAVE THIS PHONE ON THE SERVER
  // Server sends new leads / WhatsApp messages to every phone saved
  // for the user (gian: POST / DELETE /api/v1/fcm/device).
  // ============================================================

  /// Logged-in user, kept so a token refresh can save again
  static String? _email;
  static String? _ndid;

  static const _deviceIdKey = 'push_device_id';

  static const _deviceChannel = MethodChannel('eazotel/device');
  static String? _cachedDeviceId;

  static String _randomId() {
    final r = Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// One id per phone that survives reinstall / clear data, so the server
  /// updates the same row instead of adding a new one:
  ///   Android - ANDROID_ID (MainActivity.kt), changes only on factory reset
  ///   iPhone  - our own id in the Keychain (stays after the app is deleted)
  ///   else    - random id in SharedPreferences
  static Future<String> _deviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;
    String? id;

    try {
      if (Platform.isAndroid) {
        final androidId = await _deviceChannel.invokeMethod<String>(
          'androidId',
        );
        if (androidId != null && androidId.isNotEmpty) {
          id = 'android-$androidId';
        }
      } else if (Platform.isIOS) {
        const keychain = FlutterSecureStorage();
        id = await keychain.read(key: _deviceIdKey);
        if (id == null || id.isEmpty) {
          id = 'ios-${_randomId()}';
          await keychain.write(key: _deviceIdKey, value: id);
        }
      }
    } catch (e) {
      debugPrint('PUSH: device id error: $e');
    }

    if (id == null || id.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      id = prefs.getString(_deviceIdKey);
      if (id == null || id.isEmpty) {
        id = _randomId();
        await prefs.setString(_deviceIdKey, id);
      }
    }
    return _cachedDeviceId = id;
  }

  /// Called after the profile loads (DashboardController.getUser).
  static Future<void> registerDevice({
    required String email,
    required String ndid,
  }) async {
    _email = email;
    _ndid = ndid;
    await _saveDevice();
  }

  static Future<void> _saveDevice() async {
    if (kIsWeb || _email == null || _ndid == null) return;
    try {
      // owner looking inside a client account: keep the phone on the owner
      if (await TokenStorage.getOwnerAccessToken() != null) return;
      // view-only login: read-only, gets no pushes (web: no bell / socket)
      if (ViewerSession.active) return;
      if (Firebase.apps.isEmpty) return;

      final messaging = FirebaseMessaging.instance;
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;

      final permission = await messaging.getNotificationSettings();
      final info = await PackageInfo.fromPlatform();

      await ApiClient.post(
        PushApiEndpoint.device,
        body: {
          'fcmToken': token,
          'deviceId': await _deviceId(),
          'platform': Platform.isIOS ? 'ios' : 'android',
          'email': _email,
          'ndid': _ndid,
          'osVersion': Platform.operatingSystemVersion,
          'appVersion': info.version,
          'permission': permission.authorizationStatus.name,
        },
        authenticated: true,
        baseUrl: BaseUrl.production2,
      );
      pushReady = true;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_pushReadyKey, true);
      } catch (_) {}
      debugPrint('PUSH: device saved on server');
    } catch (e) {
      // no popup: the app works without it, next start tries again
      debugPrint('PUSH: device save failed: $e');
    }
  }

  /// Logout: stop pushes on this phone. Call while the login token is
  /// still saved.
  static Future<void> unregisterDevice() async {
    _email = null;
    _ndid = null;
    pushReady = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_pushReadyKey, false);
    } catch (_) {}
    if (kIsWeb || Firebase.apps.isEmpty) return;
    try {
      final deviceId = await _deviceId();
      await ApiClient.delete(
        PushApiEndpoint.device,
        body: {'deviceId': deviceId},
        authenticated: true,
        baseUrl: BaseUrl.production2,
      ).timeout(const Duration(seconds: 5));
      debugPrint('PUSH: device removed from server');
    } catch (e) {
      debugPrint('PUSH: device remove failed: $e');
    }
  }

  /// Local notifications setup + channels. Also used by the background
  /// handler, which runs in its own isolate.
  static bool _localReady = false;

  // ============================================================
  // REPLY / MARK AS READ FROM THE NOTIFICATION (no app opening)
  // ============================================================

  /// Reply sends the typed text (same API as the chat screen), then both
  /// mark the chat read and remove the notification. If sending fails the
  /// notification comes back saying so.
  static Future<void> handleAction(NotificationResponse r) async {
    final data = Uri(query: r.payload ?? '').queryParameters;
    final conversationId = data['entityId'] ?? '';
    final id = PushNotificationUi.stableId('wa:$conversationId');
    if (!_localReady) await _initLocal();

    try {
      if (r.actionId == PushNotificationUi.actionReply) {
        final text = (r.input ?? '').trim();
        if (text.isEmpty) return;
        await WhatsappMessageSand.sendWhatsappMessage(
          hid: data['hid'] ?? '',
          phone: data['phone'] ?? '',
          text: text,
        );
      }
      if (conversationId.isNotEmpty) {
        await MarkConversationAsRead.markConversationAsRead(
          conversationId: conversationId,
        );
      }
      await _local.cancel(id: id);
    } catch (e) {
      debugPrint('PUSH: notification action failed: $e');
      final name = (data['name'] ?? '').isNotEmpty
          ? data['name']!
          : '+${data['phone'] ?? ''}';
      await _local.show(
        id: id,
        title: 'Reply not sent',
        body: 'Could not send your reply to $name. Tap to open the chat.',
        payload: r.payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channels.first.id,
            _channels.first.name,
            icon: 'ic_stat_eazotel',
            color: const Color(0xFF5146E5),
          ),
        ),
      );
    }
  }

  static Future<void> _initLocal({
    void Function(NotificationResponse)? onTap,
  }) async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_eazotel'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: onTap,
      // Reply / Mark as read tapped while the app is closed
      onDidReceiveBackgroundNotificationResponse: pushActionInBackground,
    );
    _localReady = true;
    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final channel in _channels) {
      await android?.createNotificationChannel(channel);
    }
  }

  /// Draws the push (push_notification_ui.dart). iPhone shows its own
  /// banner from the apns part, so nothing to do there.
  static Future<void> _showForeground(
    RemoteMessage message, {
    bool appOpen = false,
  }) async {
    if (Platform.isIOS) return;
    // Like WhatsApp: no notification for the chat that is open right now,
    // other chats still notify
    if (appOpen &&
        message.data['category'] == 'whatsapp' &&
        Get.isRegistered<WhatsappController>() &&
        Get.find<WhatsappController>().currentConversationId.value ==
            message.data['entityId']) {
      return;
    }
    await PushNotificationUi.show(
      _local,
      PushNotificationUi.dataOf(message),
      _channelFor(message),
    );
  }

  /// App closed / in background and the push has no notification part
  /// (server pushes are data-only) -> draw it ourselves.
  /// Chat opened in the app -> remove its notification from the phone
  /// (same id as push_notification_ui.dart uses for a chat).
  static Future<void> clearChat(String conversationId) async {
    if (kIsWeb || conversationId.isEmpty) return;
    try {
      await _local.cancel(
        id: PushNotificationUi.stableId('wa:$conversationId'),
      );
    } catch (_) {}
  }

  static Future<void> showInBackground(RemoteMessage message) async {
    if (message.notification != null || !Platform.isAndroid) return;
    await _initLocal();
    await _showForeground(message);
  }

  /// Notification or one of its buttons tapped.
  /// Call -> dialer, anything else -> the right screen.
  static void _onTap(NotificationResponse r) {
    if (r.actionId == PushNotificationUi.actionReply ||
        r.actionId == PushNotificationUi.actionRead) {
      handleAction(r);
      return;
    }
    final data = Uri(query: r.payload ?? '').queryParameters;
    final phone = (data['phone'] ?? '').replaceAll(RegExp(r'[^\d+]'), '');
    if (r.actionId == PushNotificationUi.actionCall && phone.isNotEmpty) {
      launchUrl(
        Uri(scheme: 'tel', path: phone.startsWith('+') ? phone : '+$phone'),
      );
      return;
    }
    _open(data);
  }

  /// Runs when the user taps a notification (the app opens anyway).
  /// Lead -> lead details, WhatsApp -> that chat, "url" -> browser
  /// (push_router.dart).
  static void _open(Map<String, dynamic> data) => PushRouter.open(data);
}
