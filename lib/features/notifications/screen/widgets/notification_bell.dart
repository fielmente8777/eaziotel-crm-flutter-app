// ============================================================
// NOTIFICATION BELL  (top of Home, next to the menu)
//
//   🔔(3)   3 = unread notifications. Tap = Notifications page.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/notifications/controller/notification_controller.dart';
import 'package:eazotel/features/notifications/screen/notification_screen.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<NotificationController>()) {
      return const SizedBox.shrink();
    }

    final controller = Get.find<NotificationController>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final count = controller.unreadCount;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          AppIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: count == 0 ? 'Notifications' : '$count new notifications',
            color: isDark ? TAppColors.darkText : TAppColors.lightText,
            onPressed: () => Get.to(() => const NotificationScreen()),
          ),
          if (count > 0)
            Positioned(
              top: 3,
              right: 2,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 17),
                  height: 17,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: theme.scaffoldBackgroundColor,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
