// ============================================================
// NOTIFICATIONS SCREEN (same feed as the web bell, from the server)
//
//   Notifications (9)                       [🔔] [✓✓]
//   [ All ] [ Unread (9) ]
//   (All) (Leads 7) (WhatsApp 2) (Calls) (Bookings) (Eazotel)
//   TODAY
//     (💬×82) 82 new messages from Sarthak Tyagi            ●
//   YESTERDAY ...
//
// Tap = marks read + opens the lead / chat / calls. Swipe left = remove.
// Long press = mark read / unread, remove. Pull down = refresh.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/notifications/controller/notification_controller.dart';
import 'package:eazotel/features/notifications/models/server_notification.dart';
import 'package:eazotel/features/notifications/screen/widgets/notification_tile.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final NotificationController c = Get.find<NotificationController>();

  @override
  void initState() {
    super.initState();
    // fresh list every time the page opens
    c.refreshAll();
  }

  bool _onScroll(ScrollNotification s) {
    if (s.metrics.pixels > s.metrics.maxScrollExtent - 400) c.loadMore();
    return false;
  }

  void _showActions(ServerNotification n) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: BoxDecoration(
              color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  n.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? TAppColors.darkText : TAppColors.lightText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: n.isRead ? 'Mark as unread' : 'Mark as read',
                  icon: n.isRead
                      ? Icons.mark_email_unread_outlined
                      : Icons.mark_email_read_outlined,
                  variant: AppButtonVariant.tonal,
                  expand: true,
                  onPressed: () {
                    Navigator.pop(ctx);
                    c.toggleRead(n);
                  },
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Remove',
                  icon: Icons.delete_outline_rounded,
                  variant: AppButtonVariant.danger,
                  expand: true,
                  onPressed: () {
                    Navigator.pop(ctx);
                    c.remove(n);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = theme.scaffoldBackgroundColor;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;

    return Scaffold(
      backgroundColor: bg,
      body: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: RefreshIndicator(
          onRefresh: c.refreshAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: bg,
                surfaceTintColor: Colors.transparent,
                titleSpacing: 0,
                title: Obx(
                  () => Row(
                    children: [
                      Text(
                        'Notifications',
                        style: TextStyle(
                          color: text,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (c.unreadTotal.value > 0) ...[
                        const SizedBox(width: 8),
                        _CountPill(count: c.unreadTotal.value),
                      ],
                    ],
                  ),
                ),
                actions: [
                  Obx(
                    () => AppIconButton(
                      icon: c.soundOn.value
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      tooltip: c.soundOn.value ? 'Sound on' : 'Sound off',
                      onPressed: c.toggleSound,
                    ),
                  ),
                  Obx(
                    () => AppIconButton(
                      icon: Icons.done_all_rounded,
                      tooltip: 'Mark all as read',
                      color: TAppColors.primary,
                      onPressed: c.unreadTotal.value == 0
                          ? null
                          : c.markAllRead,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: PinnedHeaderDelegate(
                  height: 104,
                  background: bg,
                  child: _Filters(controller: c),
                ),
              ),
              Obx(() {
                final key = ValueKey(
                  '${c.status.value}|${c.category.value}|'
                  '${c.isLoading.value && c.items.isEmpty}|'
                  '${c.error.value != null}|${c.items.isEmpty}',
                );
                return SliverFadeIn(key: key, sliver: _body(isDark));
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(bool isDark) {
    if (c.isLoading.value && c.items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }
    if (c.error.value != null && c.items.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _Message(
          icon: Icons.cloud_off_rounded,
          title: c.error.value!,
          subtitle: 'Check your internet and try again.',
          action: AppButton(
            label: 'Try again',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.tonal,
            onPressed: c.refreshAll,
          ),
        ),
      );
    }
    if (c.items.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _Message(
          icon: Icons.notifications_none_rounded,
          title: c.status.value == 'unread'
              ? "You're all caught up"
              : 'No notifications yet',
          subtitle:
              'New leads, WhatsApp messages, missed calls and '
              'follow-ups show up here.',
        ),
      );
    }

    // section headers (Today / Yesterday / date) + rows
    final rows = <Object>[];
    String? lastLabel;
    for (final n in c.items) {
      final label = _dayLabel(n.at);
      if (label != lastLabel) {
        rows.add(label);
        lastLabel = label;
      }
      rows.add(n);
    }
    final showMore = c.hasMore.value;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
      sliver: SliverList.builder(
        itemCount: rows.length + (showMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= rows.length) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            );
          }
          final row = rows[i];
          if (row is String) return _SectionLabel(row);

          final n = row as ServerNotification;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Dismissible(
              key: ValueKey(n.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 22),
                decoration: BoxDecoration(
                  color: TAppColors.error.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: TAppColors.error,
                ),
              ),
              onDismissed: (_) => c.remove(n),
              child: NotificationTile(
                notification: n,
                onTap: () => c.open(n),
                onLongPress: () => _showActions(n),
              ),
            ),
          );
        },
      ),
    );
  }

  static String _dayLabel(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    return DateFormat('d MMM yyyy').format(at).toUpperCase();
  }
}

// ============================================================
// FILTERS (All / Unread + category chips, pinned)
// ============================================================

class _Filters extends StatelessWidget {
  const _Filters({required this.controller});

  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Obx(() {
      final unread = c.unreadTotal.value;
      final byCat = c.unreadByCategory;
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _Segment(
                  label: 'All',
                  selected: c.status.value == 'all',
                  onTap: () => c.setStatus('all'),
                ),
                const SizedBox(width: 8),
                _Segment(
                  label: unread > 0 ? 'Unread ($unread)' : 'Unread',
                  selected: c.status.value == 'unread',
                  onTap: () => c.setStatus('unread'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _Chip(
                  label: 'All types',
                  selected: c.category.value.isEmpty,
                  onTap: () => c.setCategory(''),
                ),
                for (final e in NotificationKind.filters.entries)
                  _Chip(
                    label: (byCat[e.key] ?? 0) > 0
                        ? '${e.value.label} ${byCat[e.key]}'
                        : e.value.label,
                    icon: e.value.icon,
                    color: e.value.color,
                    selected: c.category.value == e.key,
                    onTap: () => c.setCategory(e.key),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    return PressScale(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: kEaseOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? TAppColors.primary
                : (isDark ? TAppColors.darkCard : TAppColors.lightCard),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? TAppColors.primary
                  : (isDark ? TAppColors.darkBorder : TAppColors.lightBorder),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : sub,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = color ?? TAppColors.primary;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PressScale(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: kEaseOut,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? tint.withValues(alpha: .14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: selected
                    ? tint.withValues(alpha: .5)
                    : (isDark ? TAppColors.darkBorder : TAppColors.lightBorder),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: selected ? tint : sub),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? tint : sub,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Text(
        label,
        style: TextStyle(
          color: isDark
              ? TAppColors.darkSecondaryText
              : TAppColors.lightSecondaryText,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: .6,
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF97316),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: TAppColors.primary.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: TAppColors.primary, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? TAppColors.darkText : TAppColors.lightText,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: sub, fontSize: 13, height: 1.4),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
