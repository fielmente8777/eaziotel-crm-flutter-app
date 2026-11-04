// ============================================================
// NOTIFICATION TILE (one row, like the web NotificationItem)
//
//   (icon ×82)  82 new messages from Sarthak Tyagi         ●
//               Sarthak Tyagi: FC
//               24 min ago  URGENT
// ============================================================

import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/notifications/models/server_notification.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Icon + colour per category (web notificationKinds.js)
class NotificationKind {
  const NotificationKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static const lead = NotificationKind(
    'Leads',
    Icons.people_alt_rounded,
    Color(0xFF3B82F6),
  );
  static const whatsapp = NotificationKind(
    'WhatsApp',
    Icons.chat_rounded,
    Color(0xFF10B981),
  );
  static const call = NotificationKind(
    'Calls',
    Icons.call_rounded,
    Color(0xFF0EA5E9),
  );
  static const booking = NotificationKind(
    'Bookings',
    Icons.event_available_rounded,
    Color(0xFFF59E0B),
  );
  static const system = NotificationKind(
    'Eazotel',
    Icons.campaign_rounded,
    Color(0xFF64748B),
  );
  static const followUp = NotificationKind(
    'Follow-up',
    Icons.alarm_rounded,
    Color(0xFF8B5CF6),
  );

  /// Filters on the page, in this order ('' = all)
  static const filters = <String, NotificationKind>{
    'lead': lead,
    'whatsapp': whatsapp,
    'call': call,
    'booking': booking,
    'system': system,
  };

  static NotificationKind of(ServerNotification n) {
    if (n.type.endsWith('.followup')) return followUp;
    return filters[n.category] ?? system;
  }
}

String notificationTimeAgo(DateTime at) {
  final diff = DateTime.now().difference(at);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return DateFormat('d MMM').format(at);
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onLongPress,
  });

  final ServerNotification notification;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final n = notification;
    final unread = !n.isRead;
    final kind = NotificationKind.of(n);

    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;

    return PressScale(
      child: Material(
        color: unread
            ? TAppColors.primary.withValues(alpha: isDark ? .10 : .05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // icon tile + ×count
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: kind.color.withValues(alpha: .14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(kind.icon, size: 20, color: kind.color),
                      ),
                      if (n.count > 1)
                        Positioned(
                          right: -2,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark
                                    ? TAppColors.darkBorder
                                    : TAppColors.lightBorder,
                              ),
                            ),
                            child: Text(
                              '×${n.count > 99 ? '99+' : n.count}',
                              style: TextStyle(
                                color: text,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: unread ? text : sub,
                          fontSize: 14,
                          fontWeight: unread
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                      if (n.body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          n.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: sub,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            notificationTimeAgo(n.at),
                            style: TextStyle(color: sub, fontSize: 11.5),
                          ),
                          if (n.isUrgent) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: TAppColors.error.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Text(
                                'URGENT',
                                style: TextStyle(
                                  color: TAppColors.error,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .4,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // unread dot (fades out when read)
                AnimatedOpacity(
                  opacity: unread ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  curve: kEaseOut,
                  child: Container(
                    margin: const EdgeInsets.only(top: 6, left: 8),
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF97316),
                      shape: BoxShape.circle,
                    ),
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
