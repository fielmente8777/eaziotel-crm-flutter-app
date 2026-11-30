import 'package:device_preview/device_preview.dart';
import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/core/startup/app_start.dart';
import 'package:eazotel/core/update/app_update_checker.dart';
import 'package:eazotel/features/notifications/services/push_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:eazotel/routs/app_routs.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:eazotel/utils/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // one broken part must never take the whole app down
  _guardErrors();

  // pushes that come while the app is closed (has to be before runApp)
  FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

  Get.put(ThemeController());

  _printSavedAccessToken();

  // The native splash (logo) stays on screen while this check runs.
  // Then Login or Dashboard opens directly, with no splash page in between.
  final home = await AppStart.firstScreen();

  // Device Preview (a different phone frame on the computer) is now OFF by default.
  // On a real phone this was not useful, and on every tap
  // it caused the "FocusScopeNode was used after being disposed" error.
  // If you need it, run it like this:
  //   flutter run -d windows --dart-define=DEVICE_PREVIEW=true
  runApp(
    DevicePreview(
      enabled: _devicePreview,
      builder: (context) => MyApp(home: home),
    ),
  );

  // push notifications: permission, token in logs, "all_users" topic
  PushService.start();

  // "Update available" popup when Firebase Remote Config version_number is newer
  AppUpdateChecker.start();
}

// ============================================================
// APP-WIDE SAFETY NET
// - Flutter build / layout errors: logged; in release the broken widget
//   becomes a small "couldn't show" box, not a grey screen.
// - Errors nobody caught (a Future without catch, a socket callback): logged,
//   the app keeps running.
// ============================================================

void _guardErrors() {
  FlutterError.onError = (details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    } else {
      debugPrint('FLUTTER ERROR: ${details.exceptionAsString()}');
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('UNCAUGHT ERROR: $error');
    if (kDebugMode) debugPrint('$stack');
    return true; // handled: do not crash
  };

  if (!kDebugMode) {
    ErrorWidget.builder = (details) => const _BrokenPart();
  }
}

/// Shown in place of one widget that failed to build (release only)
class _BrokenPart extends StatelessWidget {
  const _BrokenPart();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? TAppColors.darkBorder : TAppColors.lightBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: TAppColors.error,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              "This part couldn't be shown",
              style: TextStyle(
                fontSize: 12.5,
                color: isDark
                    ? TAppColors.darkSecondaryText
                    : TAppColors.lightSecondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Only in debug + --dart-define=DEVICE_PREVIEW=true
const bool _devicePreview =
    kDebugMode && bool.fromEnvironment('DEVICE_PREVIEW', defaultValue: true);

/// When the app opens, prints the access token saved in SharedPreferences to the console.
/// Only in debug builds (the token is not logged in release).
Future<void> _printSavedAccessToken() async {
  if (!kDebugMode) return;

  try {
    final token = await TokenStorage.getAccessToken();

    debugPrint(
      token == null || token.isEmpty
          ? '🔑 ACCESS TOKEN: not found (user logged out)'
          : '🔑 ACCESS TOKEN: $token',
    );
  } catch (e) {
    debugPrint('🔑 ACCESS TOKEN READ ERROR: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.home});

  /// The first screen (Login or Dashboard), from AppStart.firstScreen
  final Widget home;

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = Get.find<ThemeController>();

    return Obx(
      () => GetMaterialApp(
        navigatorKey: ApiErrorHandler.navigatorKey,
        debugShowCheckedModeBanner: false,

        theme: TAppTheme.lightTheme,
        darkTheme: TAppTheme.darkTheme,

        themeMode: themeController.themeMode.value,

        // Apply its frame / language only when Device Preview is on
        locale: _devicePreview ? DevicePreview.locale(context) : null,
        builder: _devicePreview ? DevicePreview.appBuilder : null,

        home: home,
        routes: AppRoutes.routes,
      ),
    );
  }
}
