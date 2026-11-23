// ============================================================
// NOTIFICATION SETTING TAB  (Settings > Notification)
// Web: pages/Settings/Notification/Notification.jsx
//   channel summary -> lead alerts -> missed-call follow-up -> save bar
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../controller/setting_controller.dart';
import '../../screen/widgets/setting_section_card.dart';
import '../../setting_screen.dart';
import '../controller/notification_setting_controller.dart';
import '../models/notification_settings.dart';
import 'widgets/alert_matrix.dart';
import 'widgets/call_follow_up_card.dart';
import 'widgets/channel_summary.dart';
import 'widgets/notify_ui.dart';

class NotificationSettingTab extends StatelessWidget {
  const NotificationSettingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(NotificationSettingController());

    return TResponsiveBuilder(
      builder: (context, r) => Obx(() {
        if (c.isLoading.value) return _Loading(padding: r.pagePadding);
        if (c.draft.value == null) {
          return _Error(
            message:
                c.error.value ?? 'Could not load the notification settings.',
            onRetry: c.load,
          );
        }

        final sections = <Widget>[
          ChannelSummary(controller: c),
          _LeadAlerts(controller: c),
          if (c.whatsappInPlan && !c.exotelLoading.value)
            c.exotelConnected.value
                ? CallFollowUpCard(controller: c)
                : NotifyCard(
                    icon: Icons.phone_missed_outlined,
                    title: 'Missed-call follow-up',
                    description:
                        'Connect Exotel to message callers on WhatsApp when you '
                        'miss their call. These settings appear here once it is '
                        'connected.',
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton(
                        label: 'Connect Exotel',
                        icon: Icons.power_outlined,
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          await openSettings<void>(tab: SettingTab.integration);
                          c.load();
                        },
                      ),
                    ),
                  ),
        ];

        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: c.load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  r.pagePadding,
                  r.pagePadding,
                  r.pagePadding,
                  110,
                ),
                child: TCenteredContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < sections.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: FadeSlideIn(index: i, child: sections[i]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _SaveBar(controller: c),
            ),
          ],
        );
      }),
    );
  }
}

// ============================================================
// LEAD ALERTS
// ============================================================

class _LeadAlerts extends StatelessWidget {
  const _LeadAlerts({required this.controller});

  final NotificationSettingController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller;
      final waOff = !c.whatsappEnabled.value;
      // WhatsApp is a column only when the plan has it
      final columns = [
        if (c.whatsappInPlan) AlertColumn(AlertChannel.phone, disabled: waOff),
        const AlertColumn(AlertChannel.email),
      ];

      return NotifyCard(
        icon: Icons.notifications_active_outlined,
        title: 'Lead alerts',
        description:
            'Choose which new leads alert your team, on which channel, and '
            'who receives each alert.',
        padBody: false,
        footer: c.whatsappInPlan && waOff && c.whatsappConnected
            ? 'WhatsApp alerts are off. Turn them on above to choose who gets them.'
            : 'Only team members with a phone number or email address can be chosen.',
        child: AlertMatrix(controller: c, columns: columns),
      );
    });
  }
}

// ============================================================
// SAVE BAR (slides up when there are unsaved changes)
// ============================================================

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.controller});

  final NotificationSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final show = controller.isDirty;
      final saving = controller.isSaving.value;

      return IgnorePointer(
        ignoring: !show,
        child: AnimatedSlide(
          offset: show ? Offset.zero : const Offset(0, 1.2),
          duration: const Duration(milliseconds: 250),
          curve: kEaseOut,
          child: AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                    decoration: p.softCard.copyWith(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .18),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Unsaved changes',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        AppButton(
                          label: 'Discard',
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.text,
                          onPressed: saving ? null : controller.discard,
                        ),
                        const SizedBox(width: 6),
                        AppButton(
                          label: 'Save changes',
                          size: AppButtonSize.small,
                          loading: saving,
                          onPressed: controller.save,
                        ),
                      ],
                    ),
                  ),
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
// LOADING + ERROR
// ============================================================

class _Loading extends StatelessWidget {
  const _Loading({required this.padding});

  final double padding;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    Widget block(double height) => Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
      ),
    );

    return Shimmer.fromColors(
      baseColor: p.border,
      highlightColor: Color.lerp(p.border, Colors.white, p.isDark ? .12 : .7)!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        children: [block(120), block(120), block(380)],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_off_outlined, size: 48, color: p.subText),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.text, fontSize: 15),
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
