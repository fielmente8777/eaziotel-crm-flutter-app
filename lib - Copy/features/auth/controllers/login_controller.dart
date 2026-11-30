import 'dart:convert';

import 'package:eazotel/core/api/api_clint_servic.dart';
import 'package:eazotel/core/api/apiexception/api_error_handler.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/auth/services/gooogleAuth/google_auth_service.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/core/local_storage/session_cleaner.dart';
import 'package:eazotel/core/local_storage/token_storage.dart';
import 'package:eazotel/features/auth/screens/login_screen.dart';
import 'package:eazotel/features/notifications/services/push_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();

  final passwordController = TextEditingController();

  final RxBool showPassword = false.obs;

  /// Loader for the "Sign In" (email / password) button only
  final isLoading = false.obs;

  /// Loader for the "Continue with Google" button only
  final isGoogleLoading = false.obs;

  /// While any login is running, both buttons are disabled
  bool get isBusy => isLoading.value || isGoogleLoading.value;

  /// Sign In button: true after a successful email login (shows the tick)
  final signedIn = false.obs;

  /// +1 on every failed email login (makes the Sign In button shake)
  final failCount = 0.obs;

  // ============================================================
  // ERRORS (why the login failed, shown on the screen)
  // ============================================================

  /// Under the email / password fields
  final emailError = RxnString();
  final passwordError = RxnString();

  /// Banner above the Sign In button (wrong password, no internet ...)
  final errorMessage = RxnString();

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Called when the user types again
  void clearErrors() {
    emailError.value = null;
    passwordError.value = null;
    errorMessage.value = null;
  }

  /// Checks the fields before calling the API
  bool _validate(String email, String password) {
    emailError.value = email.isEmpty
        ? 'Please enter your email address'
        : !_emailPattern.hasMatch(email)
        ? 'Please enter a valid email address'
        : null;

    passwordError.value = password.isEmpty
        ? 'Please enter your password'
        : null;

    return emailError.value == null && passwordError.value == null;
  }

  /// Server message -> words the user understands
  static String _serverMessage(dynamic message) {
    final text = message?.toString().trim() ?? '';

    // nexon answers this for a wrong email OR a wrong password
    if (text.isEmpty || text.toLowerCase().contains('invalid combination')) {
      return 'Incorrect email or password. Please check your credentials and try again.';
    }

    return text;
  }

  /// Network / server errors -> a clear message
  static String _exceptionMessage(ApiException e) {
    switch (e.type) {
      case ApiExceptionType.noInternet:
        return 'No internet connection. Please check your network and try again.';
      case ApiExceptionType.timeout:
        return 'The server is taking too long to respond. Please try again.';
      case ApiExceptionType.connection:
        return 'Could not reach the server. Please try again in a moment.';
      case ApiExceptionType.tooManyRequests:
        return 'Too many login attempts. Please wait a minute and try again.';
      case ApiExceptionType.serverError:
        return 'Our server is having a problem right now. Please try again later.';
      case ApiExceptionType.unauthorized:
      case ApiExceptionType.forbidden:
        return 'Incorrect email or password. Please check your credentials and try again.';
      default:
        return e.message;
    }
  }

  void toggleShowPassword() {
    showPassword.value = !showPassword.value;
  }

  // ============================================================
  // EMAIL LOGIN
  // ============================================================

  Future<bool> login() async {
    if (isBusy) return false;

    signedIn.value = false;

    final success = await _emailLogin();

    if (success) {
      signedIn.value = true;
    } else {
      failCount.value++;
    }

    return success;
  }

  Future<bool> _emailLogin() async {
    final email = emailController.text.trim();

    final password = passwordController.text.trim();

    if (isBusy) {
      return false;
    }

    errorMessage.value = null;

    if (!_validate(email, password)) {
      return false;
    }

    isLoading.value = true;

    try {
      final response = await ApiClient.post(
        AuthApiEndpoint.login,
        authenticated: false,
        body: {
          'register': 'false',
          'emailId': email,
          'userName': '',
          'accesskey': password,
        },
      );

      debugPrint('LOGIN STATUS: ${response.statusCode}');

      debugPrint('LOGIN RESPONSE: ${response.body}');

      final Map<String, dynamic> data = jsonDecode(response.body);

      final token = data['Token'];
      final status = data['Status'];

      if (status == true && token != null && token.toString().isNotEmpty) {
        await TokenStorage.saveTokens(accessToken: token.toString());
        ApiErrorHandler.sessionStarted();

        debugPrint('TOKEN SAVED SUCCESSFULLY');

        // Remove the previous user's leftover controllers -> dashboard loads fresh data
        SessionCleaner.deleteControllers();

        // Tell the password manager to ask "Save password?".
        // This must happen BEFORE the fields are cleared.
        TextInput.finishAutofillContext(shouldSave: true);

        // Logged in -> clear the email / password fields
        emailController.clear();
        passwordController.clear();

        return true;
      }

      // { "Message": "Invalid Combinations", "Status": false, "Token": "-" }
      errorMessage.value = _serverMessage(data['Message'] ?? data['message']);

      return false;
    } on ApiException catch (e) {
      debugPrint('LOGIN API ERROR: ${e.message}');

      // Shown on the login screen (not the full-screen error page),
      // so the user can fix it and try again
      errorMessage.value = _exceptionMessage(e);

      return false;
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      errorMessage.value =
          'Something went wrong while signing in. Please try again.';

      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // GOOGLE LOGIN
  // ============================================================

  Future<bool> loginWithGoogle() async {
    if (isBusy) {
      return false;
    }

    clearErrors();

    isGoogleLoading.value = true;

    try {
      debugPrint('🔵 GOOGLE LOGIN STARTED');

      final account = await GoogleAuthService.signIn();

      if (account == null) {
        errorMessage.value = 'Google sign-in was cancelled.';
        return false;
      }

      debugPrint('👤 GOOGLE USER: ${account.email}');

      final authentication = account.authentication;

      final idToken = authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        debugPrint('❌ GOOGLE ID TOKEN NOT FOUND');

        errorMessage.value =
            'Google did not confirm your account. Please try again.';

        return false;
      }

      debugPrint('🔑 GOOGLE ID TOKEN RECEIVED$idToken');

      final response = await ApiClient.googleAuth(idToken);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);

        final token =
            data['Token'] ??
            data['token'] ??
            data['accessToken'] ??
            data['access_token'];

        if (token != null && token.toString().isNotEmpty) {
          await TokenStorage.saveTokens(accessToken: token.toString());
          ApiErrorHandler.sessionStarted();

          debugPrint('💾 BACKEND TOKEN SAVED');

          SessionCleaner.deleteControllers();

          emailController.clear();
          passwordController.clear();

          return true;
        }
      }

      String? serverMessage;
      try {
        final data = jsonDecode(response.body);
        if (data is Map) {
          serverMessage = (data['Message'] ?? data['message'])?.toString();
        }
      } catch (_) {}

      errorMessage.value =
          serverMessage ??
          'Could not sign in with this Google account. Please try again.';

      return false;
    } on ApiException catch (e) {
      debugPrint('GOOGLE API ERROR: ${e.message}');

      errorMessage.value = _exceptionMessage(e);

      return false;
    } on GoogleSignInException catch (e) {
      debugPrint('GOOGLE LOGIN ERROR: $e');

      // "[16] Account reauth failed" = this app build's SHA-1 is not
      // registered in Google Cloud (see CLAUDE.md §6), not a user mistake
      final description = e.description ?? '';
      errorMessage.value = description.contains('[16]')
          ? 'Google sign-in is not available on this app version right now. Please use email and password.'
          : e.code == GoogleSignInExceptionCode.canceled
          ? 'Google sign-in was cancelled.'
          : 'Google sign-in failed. Please try again.';

      return false;
    } catch (e) {
      debugPrint('GOOGLE LOGIN ERROR: $e');

      errorMessage.value = 'Google sign-in failed. Please try again.';

      return false;
    } finally {
      isGoogleLoading.value = false;
    }
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logoutUser(BuildContext context) async {
    // This controller can outlive the session: the next login screen
    // must start with a normal "Sign In" button and no old error
    signedIn.value = false;
    clearErrors();

    // From here no API error may open the error screen
    ApiErrorHandler.sessionEnded();

    debugPrint('🚪 LOGGING OUT');

    // 1. Leave the dashboard FIRST.
    //    Clearing while it is still on screen made it rebuild and create
    //    new controllers, which called the APIs while the token was being
    //    removed -> 401 "User is not authenticated" -> error screen.
    // There is no route named '/login' in the app, so open the screen directly
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }

    // 2. Let the dashboard's exit transition finish and its widgets go away
    await Future.delayed(const Duration(milliseconds: 500));

    // stop pushes on this phone (needs the login token, so before clearing)
    await PushService.unregisterDevice();

    try {
      // 3. Clear all controllers, SharedPreferences (token, hotel id ...)
      //    and downloaded recordings
      await SessionCleaner.clearAll();
    } catch (e) {
      debugPrint('LOGOUT ERROR: $e');

      await TokenStorage.clearTokens();
    }

    // Google logout
    try {
      await GoogleAuthService.signOut();
    } catch (e) {
      debugPrint('Google logout error: $e');
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();

    super.onClose();
  }
}
