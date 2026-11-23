// ============================================================
// EXOTEL PANEL (web: /integration/exotel, IntegrationPanels.jsx ExotelPanel)
//
//   Calling balance      amount, Healthy / Running low / Empty, bar, Recharge
//   Connection health    API keys, balance, Exotel number
//   Calls, last 30 days  total, answered, missed, talk time, View calls
//   Configuration        SID, subdomain, number, key (masked), Update keys
//
// Opens from Settings > Integration > Exotel > Manage.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/calls_management_screen.dart';
import 'package:eazotel/features/dashboard_screen/models/callAnalytisResponceModel.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../screen/widgets/setting_section_card.dart';
import '../controller/exotel_panel_controller.dart';
import '../controller/integration_setting_controller.dart';
import '../models/exotel_overview.dart';
import 'widgets/exotel_connect_dialog.dart';

const _exotelUrl = 'https://my.exotel.com/';

Color _toneColor(ExotelLevel level) => switch (level) {
  ExotelLevel.ok => TAppColors.success,
  ExotelLevel.warn => TAppColors.warning,
  ExotelLevel.error => TAppColors.error,
};

String _date(DateTime? value, {bool withTime = false}) {
  if (value == null) return '-';
  return DateFormat(
    withTime ? 'd MMM yyyy, h:mm a' : 'd MMM yyyy',
  ).format(value);
}

String _talkTime(double seconds) {
  final s = seconds.round();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m}m';
  return '${m}m ${s % 60}s';
}

Future<void> _openExotel() =>
    launchUrl(Uri.parse(_exotelUrl), mode: LaunchMode.externalApplication);

class ExotelPanelScreen extends StatefulWidget {
  const ExotelPanelScreen({super.key, required this.integrations});

  final IntegrationSettingController integrations;

  @override
  State<ExotelPanelScreen> createState() => _ExotelPanelScreenState();
}

class _ExotelPanelScreenState extends State<ExotelPanelScreen> {
  final ExotelPanelController c = Get.put(ExotelPanelController());

  @override
  void dispose() {
    Get.delete<ExotelPanelController>();
    super.dispose();
  }

  Future<void> _editKeys() async {
    await showExotelConnectDialog(
      context,
      widget.integrations,
      current: c.overview.value,
    );
    if (mounted) c.load();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Exotel',
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: c.load,
        child: Obx(() {
          final data = c.overview.value;
          final children = <Widget>[
            if (c.isLoading.value)
              const _Skeleton()
            else if (c.notOnServer.value)
              const _NotOnServer()
            else if (c.error.value != null)
              _Problem(message: c.error.value!, onRetry: c.load)
            else if (data != null) ...[
              _BalanceCard(overview: data, c: c, onEditKeys: _editKeys),
              _HealthCard(overview: data, onEditKeys: _editKeys),
            ],
            _UsageCard(c: c),
            if (!c.isLoading.value && data != null && c.error.value == null)
              _ConfigCard(overview: data, onEditKeys: _editKeys),
          ];

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < children.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: FadeSlideIn(index: i, child: children[i]),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ============================================================
// CARD SHELL
// ============================================================

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[const SizedBox(width: 8), action!],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// CALLING BALANCE
// ============================================================

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.overview,
    required this.c,
    required this.onEditKeys,
  });

  final ExotelOverview overview;
  final ExotelPanelController c;
  final VoidCallback onEditKeys;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final b = overview.balance;

    if (b == null) {
      return _Card(
        title: 'Calling balance',
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TAppColors.error.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TAppColors.error.withValues(alpha: .35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                overview.balanceErrorMessage ??
                    'Exotel did not return a balance.',
                style: TextStyle(color: p.text, fontSize: 13.5, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Obx(
                      () => AppButton(
                        label: 'Try again',
                        icon: Icons.refresh_rounded,
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                        loading: c.isRefreshing.value,
                        onPressed: c.refreshBalance,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: 'Update keys',
                      icon: Icons.key_rounded,
                      size: AppButtonSize.small,
                      onPressed: onEditKeys,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final tone = _toneColor(b.tone);
    final updated = b.updatedAt;

    return _Card(
      title: 'Calling balance',
      subtitle: b.pricingPlan != null
          ? '${b.pricingPlan} plan'
          : 'Your Exotel wallet',
      action: Obx(
        () => AppButton(
          label: 'Refresh',
          icon: Icons.refresh_rounded,
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          loading: c.isRefreshing.value,
          onPressed: c.refreshBalance,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            exotelMoney(b.amount, b.currency),
            style: TextStyle(
              color: tone,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              style: TextStyle(color: p.subText, fontSize: 12),
              children: [
                TextSpan(
                  text: b.toneLabel,
                  style: TextStyle(color: tone, fontWeight: FontWeight.w600),
                ),
                if (updated != null)
                  TextSpan(
                    text:
                        ' · updated by Exotel '
                        '${_date(updated, withTime: true)}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _BalanceBar(filled: b.filled, color: tone),
          const SizedBox(height: 8),
          Text(
            b.note,
            style: TextStyle(color: p.subText, fontSize: 11.5, height: 1.4),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Recharge on Exotel',
            icon: Icons.open_in_new_rounded,
            expand: true,
            variant: b.tone == ExotelLevel.ok
                ? AppButtonVariant.secondary
                : AppButtonVariant.primary,
            onPressed: _openExotel,
          ),
        ],
      ),
    );
  }
}

/// Bar with a tick at 25 % = the low balance level
class _BalanceBar extends StatelessWidget {
  const _BalanceBar({required this.filled, required this.color});

  final double filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return LayoutBuilder(
      builder: (context, box) {
        return SizedBox(
          height: 16,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: kEaseOut,
                height: 8,
                width: box.maxWidth * filled,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Positioned(
                left: box.maxWidth * .25,
                child: Container(
                  width: 2,
                  height: 16,
                  decoration: BoxDecoration(
                    color: p.subText,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// CONNECTION HEALTH
// ============================================================

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.overview, required this.onEditKeys});

  final ExotelOverview overview;
  final VoidCallback onEditKeys;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final checks = overview.checks;

    return _Card(
      title: 'Connection health',
      subtitle: 'Last checked ${_date(overview.checkedAt, withTime: true)}.',
      child: Column(
        children: [
          for (var i = 0; i < checks.length; i++) ...[
            if (i > 0) Divider(height: 20, color: p.border),
            _CheckRow(check: checks[i], onEditKeys: onEditKeys),
          ],
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.onEditKeys});

  final ExotelCheck check;
  final VoidCallback onEditKeys;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final color = _toneColor(check.level);
    final icon = switch (check.level) {
      ExotelLevel.ok => Icons.check_circle_rounded,
      ExotelLevel.warn => Icons.warning_amber_rounded,
      ExotelLevel.error => Icons.error_rounded,
    };

    // A button only on a row with a problem, same as web
    final Widget? action = check.level == ExotelLevel.ok
        ? null
        : check.id == 'balance'
        ? const AppButton(
            label: 'Recharge',
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: _openExotel,
          )
        : AppButton(
            label: 'Update',
            icon: Icons.key_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: onEditKeys,
          );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                check.label,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                check.detail,
                style: TextStyle(
                  color: p.subText,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (action != null) ...[const SizedBox(width: 8), action],
      ],
    );
  }
}

// ============================================================
// CALLS IN THE LAST 30 DAYS
// ============================================================

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.c});

  final ExotelPanelController c;

  @override
  Widget build(BuildContext context) {
    final CallSummary? s = c.usage.value;
    final loading = c.isUsageLoading.value;

    String count(CallMetric? metric) =>
        s == null ? '-' : '${metric?.value.round() ?? 0}';

    return _Card(
      title: 'Calls in the last 30 days',
      action: AppButton(
        label: 'View calls',
        size: AppButtonSize.small,
        variant: AppButtonVariant.text,
        onPressed: () => Get.to(() => const CallsManagementScreen()),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _MiniStat(
                icon: Icons.call_rounded,
                label: 'Total',
                value: count(s?.totalCalls),
                loading: loading,
              ),
              const SizedBox(width: 10),
              _MiniStat(
                icon: Icons.phone_callback_rounded,
                label: 'Answered',
                value: count(s?.successfulCalls),
                loading: loading,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _MiniStat(
                icon: Icons.phone_missed_rounded,
                label: 'Missed',
                value: count(s?.missedCalls),
                loading: loading,
              ),
              const SizedBox(width: 10),
              _MiniStat(
                icon: Icons.timer_outlined,
                label: 'Talk time',
                value: s == null ? '-' : _talkTime(s.totalTalkTime.value),
                loading: loading,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.loading,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.inner,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: p.subText),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.subText, fontSize: 11.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FadeSwitch(
              child: Text(
                loading ? '…' : value,
                key: ValueKey(loading ? 'loading' : value),
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CONFIGURATION
// ============================================================

class _ConfigCard extends StatelessWidget {
  const _ConfigCard({required this.overview, required this.onEditKeys});

  final ExotelOverview overview;
  final VoidCallback onEditKeys;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Configuration',
      subtitle: 'Saved encrypted. The API token is never shown.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ConfigRow('Account SID', overview.accountSid),
          _ConfigRow('Subdomain', overview.subDomain),
          _ConfigRow('Exotel number (Caller ID)', overview.virtualNumber),
          _ConfigRow('API key', overview.apiKey),
          const _ConfigRow('API token', 'Saved (hidden)'),
          _ConfigRow('Connected on', _date(overview.connectedAt)),
          _ConfigRow(
            'Keys last changed',
            _date(overview.updatedAt, withTime: true),
          ),
          const SizedBox(height: 6),
          AppButton(
            label: 'Update keys',
            icon: Icons.key_rounded,
            expand: true,
            variant: AppButtonVariant.secondary,
            onPressed: onEditKeys,
          ),
        ],
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.subText, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value ?? '-', style: TextStyle(color: p.text, fontSize: 13.5)),
        ],
      ),
    );
  }
}

// ============================================================
// LOADING / PROBLEMS
// ============================================================

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget block(double height) => Container(
      height: height,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
    );

    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: Color.lerp(
        p.border,
        Colors.white,
        p.isDark ? 0.12 : 0.7,
      )!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [block(190), const SizedBox(height: 14), block(170)],
      ),
    );
  }
}

class _NotOnServer extends StatelessWidget {
  const _NotOnServer();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return _Card(
      title: 'Calling balance',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Balance and health checks are not available on the server yet. '
            'They appear here after the next update. Calling keeps working '
            'as before.',
            style: TextStyle(color: p.subText, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 12),
          const AppButton(
            label: 'See balance on Exotel',
            icon: Icons.open_in_new_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: _openExotel,
          ),
        ],
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return _Card(
      title: 'Calling balance',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: TextStyle(color: p.subText, fontSize: 13)),
          const SizedBox(height: 12),
          AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
