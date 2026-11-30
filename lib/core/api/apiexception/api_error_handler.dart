import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/auth/controllers/login_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// API ERROR HANDLER
// A failed API never takes the whole app down. The page / section that
// called it shows its own error + "Try again" (AppErrorView).
// Only one thing is app-wide: the login session ended (refresh failed)
// -> back to the login screen, once.
// ============================================================

class ApiErrorHandler {
  ApiErrorHandler._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// true while nobody is logged in (login screen, during logout).
  /// Late API errors from the old session are ignored.
  static bool _sessionEnded = false;

  /// Logout started / app opened without a token
  static void sessionEnded() => _sessionEnded = true;

  /// Login succeeded
  static void sessionStarted() => _sessionEnded = false;

  /// For callers that used to open the error screen. Now it only logs, and
  /// handles an ended session; the caller must show the error in its own
  /// section (see AppErrorView).
  static void handle(dynamic exception) {
    if (_sessionEnded) {
      debugPrint('ℹ️ Logged out -> API error ignored: $exception');
      return;
    }
    debugPrint('⚠️ API error: $exception');
    if (exception is ApiException &&
        exception.type == ApiExceptionType.unauthorized &&
        exception.message.startsWith('Session expired')) {
      sessionExpired();
    }
  }

  /// The token could not be refreshed: sign out and open the login screen.
  /// Many calls can fail together; only the first one does this.
  static Future<void> sessionExpired() async {
    if (_sessionEnded) return;
    _sessionEnded = true;
    debugPrint('🔒 Session expired -> login screen');

    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      await TokenStorage.clearTokens();
      return;
    }

    final login = Get.isRegistered<LoginController>()
        ? Get.find<LoginController>()
        : Get.put(LoginController());
    await login.logoutUser(context);
    AppSnackbar.info(
      'Session expired',
      message: 'Please sign in again to continue.',
    );
  }

  /// Kept for old callers (nothing to reset now)
  static void reset() {}
}
