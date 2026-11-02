// ============================================================
// SETTING MENU  (the Settings navigation)
//
//   SettingTabStyle    : icon + colour of each section
//   SettingProfileCard : hotel / user card on top (tap = Profile)
//   SettingMenuList    : phone / tablet - grouped list, a row opens the
//                        section as its own page (native push)
//   SettingAside       : web / wide window - sidebar on the left, the
//                        selected section shows on the right
//
// Motion (skills/skills): menu switching is frequent -> no transition, only
// press feedback (row highlight / press scale), selection haptic. The aside's
// selected fill changes in 150 ms kEaseOut. Hover colour on web.
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/screens/dashboardScreen/widgets/app_account_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controller/setting_controller.dart';
import 'setting_section_card.dart';

/// Icon and colour of each section
extension SettingTabStyle on SettingTab {
  IconData get icon => switch (this) {
    SettingTab.profile => Icons.person_rounded,
    SettingTab.teamManagement => Icons.groups_rounded,
    SettingTab.subscription => Icons.workspace_premium_rounded,
    SettingTab.whatsapp => Icons.chat_rounded,
    SettingTab.eazbot => Icons.smart_toy_rounded,
    SettingTab.notification => Icons.notifications_rounded,
    SettingTab.integration => Icons.extension_rounded,
    SettingTab.appearance => Icons.palette_rounded,
  };

  Color get color => switch (this) {
    SettingTab.profile => const Color(0xFF6366F1),
    SettingTab.teamManagement => const Color(0xFF0EA5E9),
    SettingTab.subscription => const Color(0xFFF59E0B),
    SettingTab.whatsapp => const Color(0xFF16A34A),
    SettingTab.eazbot => const Color(0xFF8B5CF6),
    SettingTab.notification => const Color(0xFFEF4444),
    SettingTab.integration => const Color(0xFF14B8A6),
    SettingTab.appearance => const Color(0xFFEC4899),
  };
}

/// Small rounded icon tile in the section colour
class SettingIconTile extends StatelessWidget {
  const SettingIconTile({super.key, required this.tab, this.size = 34});

  final SettingTab tab;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tab.color,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(tab.icon, color: Colors.white, size: size * 0.55),
    );
  }
}

// ============================================================
// PROFILE CARD (hotel name + email, tap = Profile)
// ============================================================

class SettingProfileCard extends StatelessWidget {
  const SettingProfileCard({
    super.key,
    required this.onTap,
    this.compact = false,
  });

  final VoidCallback onTap;

  /// smaller version for the web aside
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final dashboard = Get.find<DashboardController>();

    return Obx(() {
      final user = dashboard.user.value;
      final hotel = user?.profile.hotelName.trim() ?? '';
      final email = user?.userEmail.trim() ?? '';
      final name = hotel.isNotEmpty ? hotel : 'My account';
      final avatar = compact ? 38.0 : 52.0;

      return PressScale(
        child: Container(
          decoration: p.softCard,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              splashFactory: NoSplash.splashFactory,
              child: Padding(
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Row(
                  children: [
                    Container(
                      width: avatar,
                      height: avatar,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        ),
                        borderRadius: BorderRadius.circular(avatar * 0.32),
                      ),
                      child: Text(
                        name[0].toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 16 : 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(width: compact ? 10 : 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: compact ? 13.5 : 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (email.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.subText,
                                fontSize: compact ? 11.5 : 12.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.subText),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

// ============================================================
// PHONE / TABLET: grouped list
// ============================================================

class SettingMenuList extends StatelessWidget {
  const SettingMenuList({super.key, required this.onOpen});

  /// a row was tapped
  final ValueChanged<SettingTab> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in SettingGroup.values) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
            child: Text(
              group.label.toUpperCase(),
              style: TextStyle(
                color: p.subText,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: p.softCard,
            child: Column(
              children: [
                for (final (i, tab)
                    in SettingTab.values
                        .where((t) => t.group == group)
                        .indexed) ...[
                  if (i > 0) Divider(height: 1, indent: 64, color: p.border),
                  _MenuRow(tab: tab, onTap: () => onOpen(tab)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        const SettingLogoutRow(),
        const SizedBox(height: 16),
        const SettingVersionLine(),
      ],
    );
  }
}

/// Red "Log out" row at the end of the menu (asks first)
class SettingLogoutRow extends StatelessWidget {
  const SettingLogoutRow({super.key, this.compact = false});

  /// smaller, for the web aside
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    const red = Color(0xFFDC2626);

    return PressScale(
      child: Material(
        color: red.withValues(alpha: p.isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        child: InkWell(
          borderRadius: BorderRadius.circular(compact ? 12 : 16),
          onTap: () {
            HapticFeedback.selectionClick();
            AppLogoutButton.confirmAndLogout(context);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 9 : 13,
            ),
            child: Row(
              children: [
                Container(
                  width: compact ? 30 : 36,
                  height: compact ? 30 : 36,
                  decoration: BoxDecoration(
                    color: red,
                    borderRadius: BorderRadius.circular(compact ? 9 : 11),
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: compact ? 16 : 19,
                  ),
                ),
                SizedBox(width: compact ? 12 : 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Log out',
                        style: TextStyle(
                          color: red,
                          fontSize: compact ? 14 : 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!compact)
                        Text(
                          'Sign out of this device',
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                if (!compact)
                  const Icon(Icons.chevron_right_rounded, color: red),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Eazotel · Version 1.0.6 (7)"
class SettingVersionLine extends StatelessWidget {
  const SettingVersionLine({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Eazotel  ·  ',
          style: TextStyle(
            color: p.subText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const AppVersionText(),
      ],
    );
  }
}

/// One row: coloured icon, title + subtitle, chevron.
/// Press feedback = row highlight (no scale inside a grouped card).
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.tab, required this.onTap});

  final SettingTab tab;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        highlightColor: p.border.withValues(alpha: 0.5),
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              SettingIconTile(tab: tab, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tab.label,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tab.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.subText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.subText, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WEB / WIDE: aside on the left
// ============================================================

class SettingAside extends StatelessWidget {
  const SettingAside({super.key, required this.controller});

  final SettingController controller;

  static const double width = 280;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    void select(SettingTab tab) {
      if (controller.selectedTab.value == tab) return;
      HapticFeedback.selectionClick();
      controller.selectedTab.value = tab;
    }

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.card,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
        children: [
          Text(
            'Settings',
            style: TextStyle(
              color: p.text,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Manage your account and apps',
            style: TextStyle(color: p.subText, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          SettingProfileCard(
            compact: true,
            onTap: () => select(SettingTab.profile),
          ),
          for (final group in SettingGroup.values) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 22, 10, 6),
              child: Text(
                group.label.toUpperCase(),
                style: TextStyle(
                  color: p.subText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            for (final tab in SettingTab.values.where((t) => t.group == group))
              Obx(
                () => _AsideItem(
                  tab: tab,
                  selected: controller.selectedTab.value == tab,
                  onTap: () => select(tab),
                ),
              ),
          ],
          const SizedBox(height: 20),
          const SettingLogoutRow(compact: true),
          const SizedBox(height: 14),
          const SettingVersionLine(),
        ],
      ),
    );
  }
}

class _AsideItem extends StatelessWidget {
  const _AsideItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final SettingTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final accent = p.isDark ? const Color(0xFFA5B4FC) : p.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            hoverColor: p.border.withValues(alpha: 0.35),
            splashFactory: NoSplash.splashFactory,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: kEaseOut,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? p.primary.withValues(alpha: p.isDark ? 0.18 : 0.08)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  SettingIconTile(tab: tab, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tab.label,
                      style: TextStyle(
                        color: selected ? accent : p.text,
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
