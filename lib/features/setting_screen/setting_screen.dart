// ============================================================
// SETTING SCREEN  (bottom nav > Settings, drawer > Settings)
//
// Layout changes with the available width:
//   phone / tablet (< 1024) : "Settings" large title, profile card and a
//                             grouped menu (Account / Communication / Apps).
//                             A row opens that section as its own page
//                             (SettingSectionPage, native push transition).
//   web / wide (>= 1024)    : aside on the left (SettingAside), the selected
//                             section on the right with its own header.
//
// Each section has its own folder:
//   profile/   whatsapp/   eazbot/   integration/
//   team_management/   notification/   subscription/
//
// To add a new section: add it to SettingTab (controller), make the screen in
// its folder and add it to settingSectionBody below.
// Open a section from another screen with openSettings(tab: ...).
// ============================================================

import 'package:eazotel/core/viewer/viewer_session.dart';
import 'package:eazotel/utils/res/t_breakpoints.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'controller/setting_controller.dart';
import 'eazbot/screen/eazbot_setting_tab.dart';
import 'integration/screen/integration_setting_tab.dart';
import 'notification/screen/notification_setting_tab.dart';
import 'profile/screen/profile_setting_tab.dart';
import 'profile/screen/widgets/profile_app_card.dart';
import 'screen/widgets/setting_menu.dart';
import 'screen/widgets/setting_section_card.dart';
import 'subscription/screen/subscription_setting_tab.dart';
import 'team_management/screen/team_management_setting_tab.dart';
import 'whatsapp/screen/whatsapp_setting_tab.dart';

/// Each section opens the screen from its own feature folder
Widget settingSectionBody(SettingTab tab) {
  switch (tab) {
    case SettingTab.profile:
      return const ProfileSettingTab();
    case SettingTab.whatsapp:
      return const WhatsappSettingTab();
    case SettingTab.eazbot:
      return const EazbotSettingTab();
    case SettingTab.integration:
      return const IntegrationSettingTab();
    case SettingTab.teamManagement:
      return const TeamManagementSettingTab();
    case SettingTab.notification:
      return const NotificationSettingTab();
    case SettingTab.subscription:
      return const SubscriptionSettingTab();
    case SettingTab.appearance:
      // theme choice (moved here from the Profile tab)
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const SettingAppearanceCard(),
          ),
        ),
      );
  }
}

/// Opens Settings from anywhere. With [tab]: on a phone / tablet that section
/// page opens directly, on a wide window the aside opens with it selected.
Future<T?>? openSettings<T>({SettingTab? tab}) {
  final controller = Get.put(SettingController());
  if (tab != null) controller.selectedTab.value = tab;

  final wide = Get.width >= TBreakpoints.desktop;
  if (tab != null && !wide && !ViewerSession.active) {
    return Get.to<T>(() => SettingSectionPage(tab: tab));
  }
  return Get.to<T>(() => const SettingScreen());
}

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // view-only login: no settings (web hides them), only theme + log out
    if (ViewerSession.active) return const _ViewerSettings();

    final controller = Get.put(SettingController());

    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= TBreakpoints.desktop
          ? _WideLayout(controller: controller)
          : const _MenuLayout(),
    );
  }
}

// ============================================================
// VIEW-ONLY LOGIN: who is signed in, theme, log out
// ============================================================

class _ViewerSettings extends StatelessWidget {
  const _ViewerSettings();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final ends = ViewerSession.expiresAt;
    final name = ViewerSession.name.isEmpty
        ? ViewerSession.loginId
        : ViewerSession.name;

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: p.subText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: p.text, fontSize: 13)),
          ),
        ],
      ),
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            title: Text(
              'Settings',
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: p.softCard,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.visibility_rounded,
                                  color: p.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'View-only login',
                                  style: TextStyle(
                                    color: p.primary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              name,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            line(Icons.badge_outlined, ViewerSession.loginId),
                            if (ViewerSession.hotelName.isNotEmpty)
                              line(
                                Icons.apartment_rounded,
                                ViewerSession.hotelName,
                              ),
                            if (ends != null)
                              line(
                                Icons.schedule_rounded,
                                'Signed in until '
                                '${DateFormat('d MMM, h:mm a').format(ends)}',
                              ),
                            const SizedBox(height: 10),
                            Text(
                              'You can see the dashboard but not change '
                              'anything. Ask the account owner for more access.',
                              style: TextStyle(
                                color: p.subText,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SettingAppearanceCard(),
                      const SizedBox(height: 16),
                      const SettingLogoutRow(),
                      const SizedBox(height: 12),
                      const SettingVersionLine(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PHONE / TABLET: large title + menu
// ============================================================

class _MenuLayout extends StatelessWidget {
  const _MenuLayout();

  void _open(SettingTab tab) {
    Get.find<SettingController>().selectedTab.value = tab;
    Get.to(() => SettingSectionPage(tab: tab));
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // iOS-style large title that shrinks into the bar (scroll-linked)
          SliverAppBar.large(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            title: Text(
              'Settings',
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                // tablet: a centred column, not a stretched list
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SettingProfileCard(
                        onTap: () => _open(SettingTab.profile),
                      ),
                      SettingMenuList(onOpen: _open),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One section as its own page (phone / tablet)
class SettingSectionPage extends StatelessWidget {
  const SettingSectionPage({super.key, required this.tab});

  final SettingTab tab;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            SettingIconTile(tab: tab, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tab.label,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    tab.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.subText, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(top: false, child: settingSectionBody(tab)),
    );
  }
}

// ============================================================
// WEB / WIDE: aside + content
// ============================================================

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.controller});

  final SettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingAside(controller: controller),
            Expanded(
              // switching sections is frequent -> no transition (skills)
              child: Obx(() {
                final tab = controller.selectedTab.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(28, 22, 28, 16),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: p.border)),
                      ),
                      child: Row(
                        children: [
                          SettingIconTile(tab: tab, size: 40),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tab.label,
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                Text(
                                  tab.subtitle,
                                  style: TextStyle(
                                    color: p.subText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: KeyedSubtree(
                        key: ValueKey(tab),
                        child: settingSectionBody(tab),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
