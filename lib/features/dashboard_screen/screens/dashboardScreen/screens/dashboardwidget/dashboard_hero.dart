// ============================================================
// DASHBOARD HERO + QUICK ACTIONS  (top part of the Home tab)
//
//   DashboardHero (flat, on the page background)
//     (A) Aroha Palms Resort            🔍  🔔  ≡
//         Goa ▾
//     Good morning · Tue, 14 Oct    [⚡ 4 new leads]
//
//   DashboardQuickActions: shortcuts for Leads, WhatsApp, Calls, Analytics ...
//   small round buttons (scroll sideways on phones, wrap on big screens)
//
//   DashboardSectionTitle: the same heading for every section
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/calls_management_screen.dart';
import 'package:eazotel/features/dashboard_screen/controllers/bottom_nav_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/global_search/screen/widgets/global_search_button.dart';
import 'package:eazotel/features/google_ads/screen/google_ads_screen.dart';
import 'package:eazotel/features/googleAnalytis/analytis_screen.dart';
import 'package:eazotel/features/googleAnalytis/binding/analytis_binding.dart';
import 'package:eazotel/features/marketing/screen/whatsapp_marketing_screen.dart';
import 'package:eazotel/features/notifications/screen/widgets/notification_bell.dart';
import 'package:eazotel/features/seo/screen/local_seo_screen.dart';
import 'package:eazotel/features/setting_screen/setting_screen.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

// ============================================================
// HERO
// ============================================================

class DashboardHero extends StatelessWidget {
  const DashboardHero({super.key, required this.onMenu});

  /// Tap the menu icon: open the menu (drawer)
  final VoidCallback onMenu;

  static String greeting(DateTime now) {
    // final h = now.hour;
    // if (h < 12) return 'Good morning';
    // if (h < 17) return 'Good afternoon';
    return 'Good evening22';
  }

  @override
  Widget build(BuildContext context) {
    final location = Get.find<LocationController>();
    final dashboard = Get.find<DashboardController>();
    final now = DateTime.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Obx(() {
        final hotel = location.selectedHotel.value;
        final name = hotel?.local.trim() ?? '';
        // New leads = leads created in the last 24 h, counted from the loaded
        // leads list (a front-end filter, like before — not the backend's
        // todayLeads field, which misses leads saved as `created_at` / uses the
        // server's UTC "today").
        final today = _newLeadsLast24h(dashboard.leads);
        final loading =
            dashboard.isLeadsLoading.value && dashboard.leads.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _HotelSwitcher(
                    name: name,
                    place: hotel == null
                        ? 'Choose hotel'
                        : [
                            if (hotel.city.isNotEmpty) hotel.city,
                            if (hotel.state.isNotEmpty) hotel.state,
                          ].join(', ').ifEmpty('Change hotel'),
                    text: text,
                    sub: sub,
                    onTap: location.openHotelSelector,
                  ),
                ),
                const SizedBox(width: 4),
                const GlobalSearchButton(),
                // Bell: count of unread notifications
                const NotificationBell(),
                AppIconButton(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  color: text,
                  onPressed: onMenu,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                height: 38,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${greeting(now)} · '
                        '${DateFormat('EEE, d MMM').format(now)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: sub, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FadeSwitch(
                      child: loading
                          ? const SizedBox.shrink(key: ValueKey('loading'))
                          : _TodayLeads(
                              key: ValueKey(today),
                              count: today,
                              muted: sub,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Hotel initial + name + place. Tap = change hotel.
class _HotelSwitcher extends StatelessWidget {
  const _HotelSwitcher({
    required this.name,
    required this.place,
    required this.text,
    required this.sub,
    required this.onTap,
  });

  final String name;
  final String place;
  final Color text;
  final Color sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: TAppColors.primary.withValues(
                    alpha: isDark ? .22 : .10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: name.isEmpty
                    ? const Icon(
                        Icons.apartment_rounded,
                        size: 22,
                        color: TAppColors.primary,
                      )
                    : Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                          color: TAppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Select your hotel' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: sub, fontSize: 12),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: sub,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Count of leads created in the last 24 hours, from the loaded leads list.
/// Tries the ISO `Created_at` first, then the other date fields.
int _newLeadsLast24h(List<LeadModel> leads) {
  final now = DateTime.now();
  var count = 0;
  for (final lead in leads) {
    final raw = [
      lead.createdAt,
      lead.createdAtDate,
      lead.metaCreatedDate,
    ].firstWhere((v) => (v ?? '').trim().isNotEmpty, orElse: () => null);

    final date = DateTime.tryParse(raw ?? '');
    if (date == null) continue;

    final diff = now.difference(date);
    if (!diff.isNegative && diff.inHours < 24) count++;
  }
  return count;
}

/// New leads today. Tap = Leads tab. Only coloured when there are some.
class _TodayLeads extends StatelessWidget {
  const _TodayLeads({super.key, required this.count, required this.muted});

  final int count;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: count == 0
          ? 'No new leads'
          : '$count new lead${count == 1 ? '' : 's'}',
      icon: Icons.bolt_rounded,
      size: AppButtonSize.small,
      variant: AppButtonVariant.tonal,
      color: count == 0 ? muted : TAppColors.primary,
      onPressed: () => Get.find<BottomNavController>().changeTab(1),
    );
  }
}

// ============================================================
// QUICK ACTIONS
// ============================================================

class _Action {
  const _Action(this.label, this.icon, this.color, this.onTap);

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

// not using
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = Get.find<BottomNavController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final actions = [
      _Action('Leads', Icons.people_alt_rounded, const Color(0xFF6366F1), () {
        nav.changeTab(1);
      }),
      _Action('WhatsApp', Icons.chat_rounded, const Color(0xFF22C55E), () {
        nav.changeTab(2);
      }),
      _Action('Calls', Icons.call_rounded, const Color(0xFF0EA5E9), () {
        Get.to(() => const CallsManagementScreen());
      }),
      _Action('Analytics', Icons.insights_rounded, const Color(0xFFF59E0B), () {
        Get.to(() => const Analytis(), binding: AnalytisBinding());
      }),
      _Action('Marketing', Icons.campaign_rounded, const Color(0xFFEC4899), () {
        Get.to(() => const WhatsappMarketingScreen());
      }),
      _Action(
        'Google Ads',
        Icons.ads_click_rounded,
        const Color(0xFFEF4444),
        () {
          Get.to(() => const GoogleAdsScreen());
        },
      ),
      _Action('SEO', Icons.travel_explore_rounded, const Color(0xFF10B981), () {
        Get.to(() => const LocalSeoScreen());
      }),
      _Action('Settings', Icons.settings_rounded, const Color(0xFF64748B), () {
        Get.to(() => const SettingScreen());
      }),
    ];

    Widget tile(_Action a) => SizedBox(
      width: 76,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: a.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: a.color.withValues(alpha: isDark ? .2 : .12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(a.icon, color: a.color, size: 24),
              ),
              const SizedBox(height: 6),
              Text(
                a.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? TAppColors.darkText : TAppColors.lightText,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        // Centered if everything fits in one line, otherwise scroll sideways
        final fits = box.maxWidth >= actions.length * 84 + 32;

        return SizedBox(
          height: 92,
          child: fits
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [for (final a in actions) tile(a)],
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: actions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 4),
                  itemBuilder: (_, i) => tile(actions[i]),
                ),
        );
      },
    );
  }
}

// ============================================================
// SECTION TITLE
// ============================================================

class DashboardSectionTitle extends StatelessWidget {
  const DashboardSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: TAppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? TAppColors.darkText : TAppColors.lightText,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? TAppColors.darkSecondaryText
                          : TAppColors.lightSecondaryText,
                    ),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
