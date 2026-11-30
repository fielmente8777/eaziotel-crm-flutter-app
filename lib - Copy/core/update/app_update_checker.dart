// ============================================================
// UPDATE POPUP (Firebase Remote Config), runs as soon as the app opens
// (also on the login screen):
//   min_version     e.g. 1.0.5 -> installed version lower = "Update required":
//                   the popup can't be closed (no Later, no back), the app
//                   can't be used until it is updated.
//   version_number  e.g. 1.1.3 -> installed version lower = "Update
//                   available" with Later, at most once in 24 hours.
// Checked on open (last fetched values first, then fresh ones), when the app
// comes back from the background, and live when a value is published.
// ============================================================

import 'dart:async';

import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_update_dialog.dart';

class AppUpdateChecker with WidgetsBindingObserver {
  AppUpdateChecker._();

  static final AppUpdateChecker _i = AppUpdateChecker._();

  /// newest version (soft popup with Later)
  static const versionKey = 'version_number';

  /// oldest version that may still be used (blocking popup)
  static const minVersionKey = 'min_version';

  /// Manual test: true = the "Update available" popup shows on every app
  /// open, whatever the versions are. Debug builds only; keep it false.
  static const bool forceShowForTesting = false;

  /// Manual test: true = the blocking "Update required" popup shows on every
  /// app open. Debug builds only; keep it false.
  static const bool requiredForTesting = false;

  /// "Update available" (with Later) shows at most once in this time.
  /// "Update required" is not limited: it shows on every open.
  static const softInterval = Duration(hours: 24);
  static const _lastShownKey = 'update_popup_last_shown';

  bool _started = false;
  bool _open = false;

  /// soft versions already shown in this run ("Later" = not again until restart)
  final Set<String> _shown = {};
  StreamSubscription<RemoteConfigUpdate>? _live;

  /// Called once from main.dart
  static Future<void> start() => _i._start();

  Future<void> _start() async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final rc = FirebaseRemoteConfig.instance;
      await rc.setDefaults(const {versionKey: '', minVersionKey: ''});
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          // release: Firebase allows a fresh fetch every 15 min per phone
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(minutes: 15),
        ),
      );
      WidgetsBinding.instance.addObserver(this);
      // a value published while the app is open shows at once
      _live = rc.onConfigUpdated.listen((update) async {
        if (!update.updatedKeys.contains(versionKey) &&
            !update.updatedKeys.contains(minVersionKey)) {
          return;
        }
        await rc.activate();
        unawaited(_check());
      }, onError: (_) {});
      // values from the last run first (no wait for the network), then fresh
      unawaited(_check());
      await _fetchAndCheck();
    } catch (e) {
      debugPrint('UPDATE: remote config off: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _fetchAndCheck();
  }

  Future<void> _fetchAndCheck() async {
    try {
      await FirebaseRemoteConfig.instance.fetchAndActivate();
    } catch (_) {
      // offline: use what was fetched last time
    }
    unawaited(_check());
  }

  Future<void> _check() async {
    if (_open) return;
    _open = true; // set before any await: no second popup on top
    try {
      final rc = FirebaseRemoteConfig.instance;
      final info = await PackageInfo.fromPlatform();
      final current = info.version;
      final minimum = rc.getString(minVersionKey).trim();
      var latest = rc.getString(versionKey).trim();

      // ---- blocking: below the required version ----
      final mustUpdate =
          (kDebugMode && requiredForTesting) ||
          (minimum.isNotEmpty && isNewer(minimum, current));
      if (mustUpdate) {
        final context = await _context();
        if (context == null || !context.mounted) return;
        await showAppUpdateDialog(
          context,
          latest: isNewer(latest, minimum) ? latest : minimum,
          current: current,
          packageName: info.packageName,
          required: true,
        );
        return;
      }

      // ---- soft: a newer version exists ----
      final test = kDebugMode && forceShowForTesting;
      if (test && !isNewer(latest, current)) latest = '$current (test)';
      if (latest.isEmpty || _shown.contains(latest)) return;
      if (!test && !isNewer(latest, current)) return;
      // at most once in 24 hours (kept on the phone, survives restarts)
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_lastShownKey) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!test && now - last < softInterval.inMilliseconds) return;

      final context = await _context();
      if (context == null || !context.mounted) return;
      _shown.add(latest);
      unawaited(prefs.setInt(_lastShownKey, now));
      await showAppUpdateDialog(
        context,
        latest: latest,
        current: current,
        packageName: info.packageName,
      );
    } finally {
      _open = false;
    }
  }

  /// The app's navigator, once the first screen is up (max ~10 s)
  Future<BuildContext?> _context() async {
    for (var i = 0; i < 20; i++) {
      final c = ApiErrorHandler.navigatorKey.currentContext;
      if (c != null) return c;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }

  /// "1.1.10" > "1.1.9"; build number ("+13") and letters ignored
  static bool isNewer(String latest, String current) {
    List<int> parts(String v) => v
        .split('+')
        .first
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final a = parts(latest);
    final b = parts(current);
    for (var i = 0; i < 4; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  /// tests / hot restart
  @visibleForTesting
  static Future<void> stop() async {
    await _i._live?.cancel();
    WidgetsBinding.instance.removeObserver(_i);
    _i._started = false;
    _i._shown.clear();
  }
}
