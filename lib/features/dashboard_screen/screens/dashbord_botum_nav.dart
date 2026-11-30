// ============================================================
// DASHBOARD BOTTOM NAV
//
//   Home | Leads | WhatsApp | Instagram | Settings
//
// Selected tab: filled icon inside a colored "pill".
// The Settings tab has everything: profile, locations (change hotel), theme,
// logout, app version. "View profile" at the top of the drawer opens it too.
// ============================================================

import 'package:eazotel/common/widgets/app_error_view.dart';
import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/core/access/app_access.dart';
import 'package:eazotel/features/Calls%20Management/controller/balance_alert_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/dashboard_screen.dart';
import 'package:eazotel/features/leads/screen/leads_screen.dart';
import 'package:eazotel/features/instagram/screen/instagram_screen.dart';
import 'package:eazotel/features/setting_screen/setting_screen.dart';
import 'package:eazotel/features/setting_screen/subscription/screen/subscription_plans_screen.dart';
import 'package:eazotel/features/auth/controllers/login_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/notifications/controller/notification_controller.dart';
import 'package:eazotel/features/onboarding/screen/onboarding_screen.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/whatsapp_screen.dart';
import 'package:eazotel/features/eazotel_ai/screen/widgets/ai_floating_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

class DashboardBottomNav extends StatelessWidget {
  const DashboardBottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = Get.put(DashboardController());
    void signOut() {
      final login = Get.isRegistered<LoginController>()
          ? Get.find<LoginController>()
          : Get.put(LoginController());
      login.logoutUser(context);
    }

    return Obx(() {
      // New account, no hotel: "Onboard your property" first
      if (dashboard.needsOnboarding.value == true) {
        return OnboardingScreen(onSignOut: signOut);
      }

      // The profile (hotels) itself failed: nothing can load without it, so
      // this page shows Try again in place (no app restart)
      final profileError = dashboard.userError.value;
      if (profileError != null && dashboard.user.value == null) {
        return _ProfileFailed(
          error: profileError,
          retrying: dashboard.isLoading.value,
          onRetry: dashboard.getUser,
          onSignOut: signOut,
        );
      }

      final active = dashboard.isSubscriptionActive.value;
      if (active == false) {
        // Plan expired: go straight to the "Choose your plan" (renew) screen
        return SubscriptionPlansScreen(
          onRecheck: dashboard.getUser,
          onSignOut: signOut,
        );
      }
      return const _DashboardContent();
    });
  }
}

/// Profile could not load: error + Try again + Sign out
class _ProfileFailed extends StatelessWidget {
  const _ProfileFailed({
    required this.error,
    required this.retrying,
    required this.onRetry,
    required this.onSignOut,
  });

  final Object error;
  final bool retrying;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AppErrorView(
                error: error,
                title: "Couldn't load your account",
                onRetry: onRetry,
                retrying: retrying,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AppButton(
                label: 'Sign out',
                onPressed: onSignOut,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent();

  /// Tab indexes the user may open: Home 0, Leads 1, WhatsApp 2, Settings 3,
  /// Instagram 4 (shown before Settings; Settings keeps 3 for old links)
  static List<int> _visibleTabs() => [
    0,
    if (AppAccess.can(AppArea.leads)) 1,
    if (AppAccess.can(AppArea.whatsapp)) 2,
    4,
    3,
  ];

  static const String _whatsappIcon =
      'assets/bottomNavigationIcon/whatsapp.svg';
  static const String _instagramIcon =
      'assets/bottomNavigationIcon/instagram.svg';

  Widget _svg(String asset, Color color) => SvgPicture.asset(
    asset,
    width: 22,
    height: 22,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(BottomNavController());

    // As soon as the app opens: WhatsApp socket connects + notifications start
    // (no need to wait for the WhatsApp tab to open)
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController(), permanent: true);
    }
    // Calling balance low / used up -> pop-up when the app opens
    if (!Get.isRegistered<BalanceAlertController>()) {
      Get.put(BalanceAlertController(), permanent: true);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final barColor = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
    final idle = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    // Dark theme: chamakdar indigo pill + safed icon + lavender label
    // Light theme: primary, same as before
    final pill = isDark
        ? const Color(0xFF6366F1)
        : TAppColors.primary.withValues(alpha: .12);
    final activeIcon = isDark ? Colors.white : TAppColors.primary;
    final activeLabel = isDark ? const Color(0xFFC7D2FE) : TAppColors.primary;

    // Status bar: SafeArea is INSIDE the Scaffold, so the area behind the
    // time / battery gets the page colour (it showed the white Android window
    // when SafeArea wrapped the Scaffold). Icons light on dark, dark on light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      // Ask Eazotel AI button floats over every tab (movable, see
      // eazotel_ai/screen/widgets/ai_floating_button.dart)
      child: Stack(
        children: [
          Scaffold(
            body: SafeArea(
              bottom: false,
              child: Obx(() {
                // a tab the member has no access to shows Home
                if (!_visibleTabs().contains(controller.selectedIndex.value)) {
                  return DashboardScreen(controller: controller);
                }
                switch (controller.selectedIndex.value) {
                  case 1:
                    return LeadsScreen(controller: controller);
                  case 2:
                    return whatsapp(controller: controller);
                  case 3:
                    return const SettingScreen();
                  case 4:
                    return const InstagramScreen();
                  default:
                    return DashboardScreen(controller: controller);
                }
              }),
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: barColor,
                border: Border(top: BorderSide(color: border)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? .3 : .06),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Obx(() {
                final tabs = _visibleTabs();
                final selected = tabs.indexOf(controller.selectedIndex.value);
                final all = [
                  const NavigationDestination(
                    icon: Icon(Icons.space_dashboard_outlined),
                    selectedIcon: Icon(Icons.space_dashboard_rounded),
                    label: 'Home',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.people_outline_rounded),
                    selectedIcon: Icon(Icons.people_alt_rounded),
                    label: 'Leads',
                  ),
                  NavigationDestination(
                    icon: _svg(_whatsappIcon, idle),
                    selectedIcon: _svg(_whatsappIcon, activeIcon),
                    label: 'WhatsApp',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: 'Settings',
                  ),
                  NavigationDestination(
                    icon: _svg(_instagramIcon, idle),
                    selectedIcon: _svg(_instagramIcon, activeIcon),
                    label: 'Instagram',
                  ),
                ];
                return NavigationBarTheme(
                  data: NavigationBarThemeData(
                    backgroundColor: barColor,
                    surfaceTintColor: Colors.transparent,
                    indicatorColor: pill,
                    indicatorShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    labelTextStyle: WidgetStateProperty.resolveWith(
                      (states) => TextStyle(
                        fontSize: 11.5,
                        fontWeight: states.contains(WidgetState.selected)
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: states.contains(WidgetState.selected)
                            ? activeLabel
                            : idle,
                      ),
                    ),
                    iconTheme: WidgetStateProperty.resolveWith(
                      (states) => IconThemeData(
                        size: 24,
                        color: states.contains(WidgetState.selected)
                            ? activeIcon
                            : idle,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    height: 66,
                    elevation: 0,
                    selectedIndex: selected < 0 ? 0 : selected,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    onDestinationSelected: (i) => controller.changeTab(tabs[i]),
                    destinations: [for (final t in tabs) all[t]],
                  ),
                );
              }),
            ),
          ),
          Positioned.fill(
            child: AiFloatingButton(
              // keep the bottom navigation free
              bottomInset: 66 + MediaQuery.paddingOf(context).bottom + 4,
            ),
          ),
        ],
      ),
    );
  }
}
