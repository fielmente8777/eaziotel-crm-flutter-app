import 'package:envied/envied.dart';

part 'env.g.dart';

@Envied(path: '.env')
abstract class Env {
  @EnviedField(varName: 'API_KEY', obfuscate: true)
  static final String apiKey = _Env.apiKey;

  @EnviedField(varName: 'API_KEY_2', obfuscate: true)
  static final String apiKey2 = _Env.apiKey2;

  @EnviedField(varName: 'API_KEY_3', obfuscate: true)
  static final String apiKey3 = _Env.apiKey3;

  @EnviedField(varName: 'API_KEY_4', obfuscate: true)
  static final String apiKey4 = _Env.apiKey4;

  @EnviedField(varName: 'API_KEY_5', obfuscate: true)
  static final String apiKey5 = _Env.apiKey5;

  /// Razorpay Key ID only. The Razorpay SECRET must never be added here:
  /// everything in this class is built into the APK and can be extracted.
  /// The secret belongs on the server (it creates and verifies orders).
  @EnviedField(varName: 'RAZORPAY_KEY_ID', obfuscate: true)
  static final String razorpayKeyId = _Env.razorpayKeyId;
}
