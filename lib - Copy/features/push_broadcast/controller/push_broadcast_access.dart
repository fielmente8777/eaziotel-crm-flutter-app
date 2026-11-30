// ============================================================
// Is the signed-in person the Eazotel owner? (drawer shows
// "Send notification" only then). The server decides
// (gian PUSH_ADMIN_EMAILS); asked once per login.
// ============================================================

import 'package:get/get.dart';

import '../services/push_broadcast_service.dart';

class PushBroadcastAccess {
  PushBroadcastAccess._();

  static final allowed = false.obs;
  static bool _asked = false;

  /// Safe to call from build: asks the server only once
  static void ensureChecked() {
    if (_asked) return;
    _asked = true;
    PushBroadcastService.isAllowed()
        .then((ok) => allowed.value = ok)
        .catchError((_) {
          // offline / older server: ask again next time the menu opens
          _asked = false;
          return false;
        });
  }

  /// Logout / login: forget the answer
  static void reset() {
    _asked = false;
    allowed.value = false;
  }
}
