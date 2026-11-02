// ============================================================
// SETTINGS > SUBSCRIPTION TAB  (web: pages/Wallet/Subscription.jsx)
//
//   Hero     : "YOUR PLAN", name, price / month, status (Free trial / active),
//              days left (orange when <= 7), period bar start -> end,
//              Upgrade plan / Choose a plan + Manage billing (portal)
//   Warning  : ending soon (<= 7 days)
//   Facts    : Started | Renews / ends | Auto renew | Support
//   Limits   : every plan limit (team members, AI credits, leads ...)
//   Apps     : "X of Y active", Active / Expired
//   Payments : wide = table, phone = cards, 10 at a time + Show more
//   No plan  : "No active plan" + See plans
//
// Motion (skills/skills): the period bar fills once (300 ms kEaseOut),
// sections rise in (FadeSlideIn, 50 ms stagger), press scale on buttons.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/features/setting_screen/subscription/model/subscription_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../controller/subscription_controller.dart';

const Color _orange = Color(0xFFFF6A13);
const Color _green = Color(0xFF16A34A);
const Color _red = Color(0xFFDC2626);
const Color _amber = Color(0xFFF59E0B);

final _money = NumberFormat('#,##,##0', 'en_IN');
String _date(DateTime? d) =>
    d == null ? '—' : DateFormat('dd MMM yyyy').format(d.toLocal());

/// "aiCreditsMonthly" -> "Ai Credits Monthly"
String _humanize(String key) {
  final spaced = key.replaceAllMapped(
    RegExp(r'([A-Z])'),
    (m) => ' ${m.group(1)}',
  );
  return spaced.isEmpty
      ? key
      : spaced[0].toUpperCase() + spaced.substring(1).trim();
}

class SubscriptionSettingTab extends StatelessWidget {
  const SubscriptionSettingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(SubscriptionController());

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final pad = w < 640 ? 14.0 : 20.0;

        return RefreshIndicator(
          onRefresh: c.load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(pad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Obx(() {
                  final sub = c.subscription;

                  if (c.isLoading.value && sub == null) {
                    return const _Skeleton();
                  }
                  if (c.errorMessage.value != null && sub == null) {
                    return _Message(
                      icon: Icons.error_outline_rounded,
                      color: _red,
                      title: 'Could not load your subscription.',
                      action: AppButton(
                        label: 'Try again',
                        icon: Icons.refresh_rounded,
                        variant: AppButtonVariant.secondary,
                        size: AppButtonSize.small,
                        onPressed: c.load,
                      ),
                    );
                  }
                  if (sub == null) {
                    return _Message(
                      icon: Icons.inventory_2_outlined,
                      color: _orange,
                      title: 'No active plan',
                      text:
                          'Choose a plan to unlock WhatsApp, Eazbot, the booking engine and more.',
                      action: AppButton(
                        label: 'See plans',
                        icon: Icons.workspace_premium_rounded,
                        size: AppButtonSize.small,
                        color: _orange,
                        onPressed: c.upgradePlan,
                      ),
                    );
                  }

                  final sections = <Widget>[
                    _Hero(sub: sub, c: c),
                    if (sub.endingSoon) _EndingSoon(sub: sub),
                    _Facts(sub: sub, wide: w >= 640),
                    if (sub.plan.limits.isNotEmpty)
                      _Limits(limits: sub.plan.limits, wide: w >= 640),
                    if (sub.apps.isNotEmpty) _Apps(sub: sub, width: w),
                    _Payments(c: c, wide: w >= 760),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, s) in sections.indexed) ...[
                        if (i > 0) const SizedBox(height: 14),
                        FadeSlideIn(index: i, child: s),
                      ],
                    ],
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// HERO
// ============================================================

class _Hero extends StatelessWidget {
  const _Hero({required this.sub, required this.c});

  final SubscriptionModel sub;
  final SubscriptionController c;

  @override
  Widget build(BuildContext context) {
    final plan = sub.plan;
    final days = sub.daysLeft;
    final soon = sub.endingSoon;
    final status = sub.status.toUpperCase();

    Widget chip(String text, {IconData? icon, Color? color}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF152547), Color(0xFF1E3A8A)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // soft orange glow in the corner (web: blurred circle)
          Positioned(
            right: -60,
            top: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _orange.withValues(alpha: 0.35),
                    _orange.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'YOUR PLAN',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  plan.name.isEmpty ? 'Plan' : plan.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                if (plan.price > 0)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '₹${_money.format(plan.price)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: ' / month',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (status.isNotEmpty)
                      chip(sub.isTrial ? 'Free trial' : status.toLowerCase()),
                    chip(
                      days == 0
                          ? 'Ends today'
                          : '$days ${days == 1 ? 'day' : 'days'} left',
                      icon: Icons.workspace_premium_rounded,
                      color: soon ? _orange : null,
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ---------- period bar ----------
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 6,
                    color: Colors.white.withValues(alpha: 0.2),
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: sub.usedFraction),
                      duration: reduceMotion(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: kEaseOut,
                      builder: (_, v, _) => FractionallySizedBox(
                        widthFactor: v,
                        heightFactor: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: soon ? _orange : Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                DefaultTextStyle(
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11.5,
                  ),
                  child: Row(
                    children: [
                      Text(_date(sub.startDate)),
                      const Spacer(),
                      if (sub.totalDays > 0)
                        Text('${sub.totalDays}-day period'),
                      const Spacer(),
                      Text(_date(sub.endDate)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppButton(
                      label: sub.isTrial ? 'Choose a plan' : 'Upgrade plan',
                      icon: Icons.workspace_premium_rounded,
                      color: _orange,
                      size: AppButtonSize.small,
                      onPressed: c.upgradePlan,
                    ),
                    AppButton(
                      label: 'Manage billing',
                      icon: Icons.open_in_new_rounded,
                      variant: AppButtonVariant.tonal,
                      color: Colors.white,
                      size: AppButtonSize.small,
                      onPressed: c.manageBilling,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EndingSoon extends StatelessWidget {
  const _EndingSoon({required this.sub});

  final SubscriptionModel sub;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _amber.withValues(alpha: p.isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule_rounded, color: _amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your ${sub.isTrial ? 'trial' : 'plan'} ends on ${_date(sub.endDate)}. '
              'Choose a plan before then to keep using the dashboard without interruption.',
              style: TextStyle(
                color: p.isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFFB45309),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FACTS / LIMITS
// ============================================================

class _Facts extends StatelessWidget {
  const _Facts({required this.sub, required this.wide});

  final SubscriptionModel sub;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final support = sub.plan.support.trim();
    final facts = [
      (Icons.event_available_rounded, 'Started', _date(sub.startDate)),
      (Icons.event_rounded, 'Renews / ends', _date(sub.endDate)),
      (Icons.autorenew_rounded, 'Auto renew', sub.autoRenew ? 'On' : 'Off'),
      (Icons.headset_mic_rounded, 'Support', support.isEmpty ? '—' : support),
    ];

    return _Grid(
      columns: wide ? 4 : 2,
      children: [
        for (final f in facts) _Tile(icon: f.$1, label: f.$2, value: f.$3),
      ],
    );
  }
}

class _Limits extends StatelessWidget {
  const _Limits({required this.limits, required this.wide});

  final Map<String, dynamic> limits;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return _Card(
      icon: Icons.tune_rounded,
      title: 'Plan limits',
      child: _Grid(
        columns: wide ? 3 : 2,
        children: [
          for (final e in limits.entries)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _humanize(e.key),
                    style: TextStyle(color: p.subText, fontSize: 11.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.value is num ? _money.format(e.value) : '${e.value}',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// APPS
// ============================================================

class _Apps extends StatelessWidget {
  const _Apps({required this.sub, required this.width});

  final SubscriptionModel sub;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final cols = width >= 1000 ? 3 : (width >= 640 ? 2 : 1);

    return _Card(
      icon: Icons.apps_rounded,
      title: 'Apps in your plan',
      subtitle: '${sub.activeApps} of ${sub.apps.length} active',
      child: _Grid(
        columns: cols,
        children: [
          for (final app in sub.apps)
            Opacity(
              opacity: app.isExpired ? 0.6 : 1,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.name.isEmpty ? 'App' : app.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${app.isTrial ? 'Trial · ' : ''}until ${_date(app.endDate)}',
                            style: TextStyle(color: p.subText, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    _Badge(
                      text: app.isExpired ? 'Expired' : 'Active',
                      color: app.isExpired ? p.subText : _green,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// PAYMENTS
// ============================================================

class _Payments extends StatelessWidget {
  const _Payments({required this.c, required this.wide});

  final SubscriptionController c;
  final bool wide;

  static Color _tone(String status) => switch (status.toUpperCase()) {
    'SUCCESS' || 'PAID' => _green,
    'CREATED' || 'PENDING' => _amber,
    'FAILED' => _red,
    _ => Colors.grey,
  };

  static String _amount(PaymentModel pay) {
    final cur = pay.currency.toUpperCase();
    final sym = cur.isEmpty || cur == 'INR' ? '₹' : '$cur ';
    return '$sym${_money.format(pay.amount)}';
  }

  static String _when(DateTime? d) =>
      d == null ? '—' : DateFormat('dd MMM yyyy, hh:mm a').format(d.toLocal());

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return _Card(
      icon: Icons.receipt_long_rounded,
      title: 'Payments',
      subtitle: 'Every payment for your plan.',
      child: Obx(() {
        final all = c.payments;
        final shown = c.visiblePayments;

        if (all.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              'No payments yet${c.subscription?.isTrial == true ? ". You're on the free trial." : '.'}',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          );
        }

        final mono = TextStyle(
          color: p.subText,
          fontSize: 11.5,
          fontFamily: 'monospace',
        );

        Widget list;
        if (wide) {
          final head = TextStyle(
            color: p.subText,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          );
          Widget row(List<Widget> cells, {Color? bg}) => Container(
            color: bg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Expanded(flex: 3, child: cells[0]),
                Expanded(flex: 2, child: cells[1]),
                Expanded(flex: 2, child: cells[2]),
                Expanded(flex: 3, child: cells[3]),
                Expanded(flex: 3, child: cells[4]),
              ],
            ),
          );

          list = Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                row([
                  Text('DATE', style: head),
                  Text('AMOUNT', style: head),
                  Text('STATUS', style: head),
                  Text('PAYMENT ID', style: head),
                  Text('ORDER ID', style: head),
                ], bg: p.inner),
                for (final pay in shown) ...[
                  Divider(height: 1, color: p.border),
                  row([
                    Text(
                      _when(pay.createdAt),
                      style: TextStyle(color: p.text, fontSize: 12.5),
                    ),
                    Text(
                      _amount(pay),
                      style: TextStyle(
                        color: p.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _Badge(
                        text: pay.status.toLowerCase(),
                        color: _tone(pay.status),
                      ),
                    ),
                    SelectableText(
                      pay.paymentId.isEmpty ? '—' : pay.paymentId,
                      style: mono,
                    ),
                    SelectableText(pay.orderId, style: mono),
                  ]),
                ],
              ],
            ),
          );
        } else {
          list = Column(
            children: [
              for (final pay in shown)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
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
                          Expanded(
                            child: Text(
                              _amount(pay),
                              style: TextStyle(
                                color: p.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          _Badge(
                            text: pay.status.toLowerCase(),
                            color: _tone(pay.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _when(pay.createdAt),
                        style: TextStyle(color: p.subText, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        'Payment: ${pay.paymentId.isEmpty ? '—' : pay.paymentId}',
                        style: mono,
                      ),
                      SelectableText('Order: ${pay.orderId}', style: mono),
                    ],
                  ),
                ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            list,
            if (c.hasMorePayments) ...[
              const SizedBox(height: 10),
              Center(
                child: AppButton(
                  label: 'Show more',
                  icon: Icons.expand_more_rounded,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: c.showMorePayments,
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

// ============================================================
// SMALL PARTS
// ============================================================

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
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
              Icon(icon, size: 18, color: p.subText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: p.subText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.isEmpty ? '—' : text,
        style: TextStyle(
          color: isDark ? Color.lerp(color, Colors.white, .35) : color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Equal-width tiles in [columns] columns
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final w = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final c in children) SizedBox(width: w, child: c)],
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.color,
    required this.title,
    this.text,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget box(double h) => Container(
      height: h,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
    );

    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: p.inner,
      child: Column(children: [box(220), box(80), box(160), box(180)]),
    );
  }
}
