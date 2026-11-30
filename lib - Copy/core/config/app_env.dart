// ============================================================
// APP ENV
//
// Values come from the .env file through envied (lib/env.dart).
// .env, lib/env.dart and lib/env.g.dart are in .gitignore, so keys
// never go to GitHub.
//
// To change a key: edit .env, then run
//   dart run build_runner build --delete-conflicting-outputs
// ============================================================

import 'package:eazotel/env.dart';

class AppEnv {
  AppEnv._();

  /// Razorpay Key ID (RAZORPAY_KEY_ID in .env).
  /// Only the key ID is used in the app; the secret stays on the server.
  static String get razorpayBillingKeyId => Env.razorpayKeyId;
}
