import 'package:eazotel/features/auth/controllers/login_controller.dart';
import 'package:eazotel/features/auth/screens/forgot_password_screen.dart';
import 'package:eazotel/features/auth/screens/widgets/auth_motion.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashbord_botum_nav.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  /// How long the green "Signed in" tick stays before the dashboard opens
  static const Duration _successHold = Duration(milliseconds: 650);

  void _openDashboard(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardBottomNav()),
      (route) => false,
    );
  }

  /// Email + password. Success -> tick animation, then the dashboard.
  /// Failure -> the button shakes and the banner says why.
  Future<void> _emailLogin(
    BuildContext context,
    LoginController controller,
  ) async {
    FocusScope.of(context).unfocus();

    final success = await controller.login();

    if (!success || !context.mounted) return;

    await Future.delayed(_successHold);

    if (context.mounted) _openDashboard(context);

    // Once this screen has left (after the page transition), put the button
    // back to "Sign In" for the next time the login screen opens
    Future.delayed(
      const Duration(milliseconds: 700),
      () => controller.signedIn.value = false,
    );
  }

  /// Both "Continue with Google" and "Sign up" run this.
  /// A new account has no hotel, so the dashboard shows onboarding by itself.
  Future<void> _googleLogin(
    BuildContext context,
    LoginController controller,
  ) async {
    final success = await controller.loginWithGoogle();

    if (!context.mounted) {
      return;
    }

    // On failure the reason is shown in the error banner (controller.errorMessage)
    if (success) _openDashboard(context);
  }

  /// Why the login failed. Slides / fades in and out.
  /// (Later this can show a custom Lottie animation instead of the icon.)
  Widget _errorBanner(LoginController controller) {
    return Obx(() {
      final message = controller.errorMessage.value;

      return AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: kEaseOut,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: kEaseOut,
          switchOutCurve: kEaseOut,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, -0.15),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: message == null
              ? const SizedBox(width: double.infinity)
              : Container(
                  key: ValueKey(message),
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          style: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => controller.errorMessage.value = null,
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      );
    });
  }

  /// Rounded field with a soft fill (focused: primary border)
  InputDecoration _fieldDecoration(
    ThemeData theme, {
    required String hint,
    required Widget suffix,
    String? error,
  }) {
    final radius = BorderRadius.circular(12);
    final fill = theme.brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.05)
        : TAppColors.primary.withValues(alpha: 0.04);

    return InputDecoration(
      hintText: hint,
      suffixIcon: suffix,
      errorText: error,
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.25),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: TAppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(LoginController());

    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    final isDarkMode = theme.brightness == Brightness.light;

    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Scaffold(
      body: Container(
        // soft brand glow at the top
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [
              TAppColors.primary.withValues(alpha: 0.10),
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            // Connects email + password to the password manager (Google / iCloud).
            // Saving happens only after a successful login (in LoginController).
            child: AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 55),

                  // ==================================================
                  // LOGO
                  // ==================================================
                  FadeSlideIn(
                    index: 0,
                    child: Center(
                      child: Visibility(
                        visible: !isDarkMode,
                        child: SvgPicture.asset(
                          'assets/image/eazotel.svg',
                          width: screenWidth * 0.35,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 42),

                  // ==================================================
                  // WELCOME
                  // ==================================================
                  FadeSlideIn(
                    index: 1,
                    child: Column(
                      children: [
                        Center(
                          child: Text(
                            'Welcome back',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Sign in to your HotelCRM account',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ==================================================
                  // EMAIL
                  // ==================================================
                  FadeSlideIn(
                    index: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('EMAIL ADDRESS', style: labelStyle),
                        const SizedBox(height: 8),
                        Obx(
                          () => TextFormField(
                            controller: controller.emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            // Giving only the "username": "email" hint makes the password manager
                            // treat this field as a plain email field, not the login username
                            autofillHints: const [AutofillHints.username],
                            onChanged: (_) => controller.clearErrors(),
                            decoration: _fieldDecoration(
                              theme,
                              hint: 'your@email.com',
                              suffix: const Icon(Icons.mail_outline),
                              error: controller.emailError.value,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ==================================================
                  // PASSWORD
                  // ==================================================
                  FadeSlideIn(
                    index: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PASSWORD', style: labelStyle),
                        const SizedBox(height: 8),
                        Obx(
                          () => TextFormField(
                            controller: controller.passwordController,
                            obscureText: !controller.showPassword.value,
                            enableInteractiveSelection: true,
                            keyboardType: TextInputType.visiblePassword,
                            textInputAction: TextInputAction.done,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: const [AutofillHints.password],
                            onChanged: (_) => controller.clearErrors(),
                            onFieldSubmitted: (_) =>
                                _emailLogin(context, controller),
                            decoration: _fieldDecoration(
                              theme,
                              hint: '••••••••',
                              error: controller.passwordError.value,
                              suffix: IconButton(
                                onPressed: controller.toggleShowPassword,
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 150),
                                  switchInCurve: kEaseOut,
                                  switchOutCurve: kEaseOut,
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: ScaleTransition(
                                          scale: Tween(
                                            begin: 0.9,
                                            end: 1.0,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                  child: Icon(
                                    controller.showPassword.value
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    key: ValueKey(
                                      controller.showPassword.value,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // ==================================================
                  // FORGOT PASSWORD
                  // ==================================================
                  FadeSlideIn(
                    index: 4,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ForgotPasswordScreen(
                              email: controller.emailController.text.trim(),
                            ),
                          ),
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ==================================================
                  // WHY THE LOGIN FAILED
                  // ==================================================
                  _errorBanner(controller),

                  // ==================================================
                  // SIGN IN BUTTON (press / loading / success / shake)
                  // ==================================================
                  FadeSlideIn(
                    index: 5,
                    child: Obx(
                      () => AnimatedAuthButton(
                        label: 'Sign In',
                        status: controller.signedIn.value
                            ? AuthButtonStatus.success
                            : controller.isLoading.value
                            ? AuthButtonStatus.loading
                            : AuthButtonStatus.idle,
                        errorCount: controller.failCount.value,
                        // Disabled while Google login runs too
                        onPressed: controller.isGoogleLoading.value
                            ? null
                            : () => _emailLogin(context, controller),
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  // ==================================================
                  // OR
                  // ==================================================
                  FadeSlideIn(
                    index: 6,
                    child: Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or continue with',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ==================================================
                  // GOOGLE LOGIN
                  // ==================================================
                  FadeSlideIn(
                    index: 7,
                    child: Obx(
                      () => PressScale(
                        enabled: !controller.isBusy,
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              side: BorderSide(
                                color:
                                    theme.dividerTheme.color ??
                                    theme.colorScheme.outline,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.g_mobiledata,
                              color: Colors.red,
                              size: 30,
                            ),
                            label: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              switchInCurve: kEaseOut,
                              switchOutCurve: kEaseOut,
                              child: controller.isGoogleLoading.value
                                  ? const SizedBox(
                                      key: ValueKey('loading'),
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Continue with Google',
                                      key: ValueKey('label'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                            ),
                            onPressed: controller.isBusy
                                ? null
                                : () => _googleLogin(context, controller),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ==================================================
                  // SIGN UP
                  // ==================================================
                  // New account = sign in with Google. The server creates the account,
                  // then the "Onboard your property" form opens (same as web)
                  FadeSlideIn(
                    index: 8,
                    child: Center(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Obx(
                            () => InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: controller.isBusy
                                  ? null
                                  : () => _googleLogin(context, controller),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Sign up with Google',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
