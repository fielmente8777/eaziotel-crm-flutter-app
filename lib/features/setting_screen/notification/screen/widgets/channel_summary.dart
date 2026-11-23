// ============================================================
// CHANNEL SUMMARY  (web: Notification/components/ChannelSummary.jsx)
// WhatsApp / Email / Call follow-up at a glance. The WhatsApp switch
// turns the whole channel on or off and saves straight away.
// ============================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/notification_setting_controller.dart';
import '../../models/notification_settings.dart';
import 'notify_ui.dart';

class ChannelSummary extends StatelessWidget {
  const ChannelSummary({super.key, required this.controller});

  final NotificationSettingController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller;
      final draft = c.draft.value!;
      final total = LeadSource.all.length;
      final inPlan = c.whatsappInPlan;
      final waLoading = c.whatsappLoading.value;
      final waOn = c.whatsappEnabled.value;
      final waCount = draft.countOn(AlertChannel.phone);
      final emailCount = draft.countOn(AlertChannel.email);

      final whatsapp = _Tile(
        icon: Icons.chat_outlined,
        color: const Color(0xFF10B981),
        title: 'WhatsApp',
        badge: !inPlan
            ? const NotifyBadge('Not in plan')
            : waLoading
            ? null
            : !c.whatsappConnected
            ? const NotifyBadge('Not connected', tone: BadgeTone.amber)
            : waOn
            ? const NotifyBadge('On', tone: BadgeTone.green)
            : const NotifyBadge('Off'),
        action: inPlan
            ? NotifySwitch(
                value: waOn,
                onChanged: c.whatsappConnected ? c.toggleWhatsapp : null,
              )
            : null,
        text: !inPlan
            ? 'Upgrade your plan to alert your team on WhatsApp.'
            : !waLoading && !c.whatsappConnected
            ? 'Connect WhatsApp Business under Settings → WhatsApp to send alerts.'
            : '$waCount of $total lead sources alert on WhatsApp. '
                  'The switch saves straight away.',
      );

      final email = _Tile(
        icon: Icons.mail_outline_rounded,
        color: const Color(0xFF3B82F6),
        title: 'Email',
        badge: emailCount > 0
            ? const NotifyBadge('On', tone: BadgeTone.green)
            : const NotifyBadge('Off'),
        text: '$emailCount of $total lead sources send an email alert.',
      );

      final exLoading = c.exotelLoading.value;
      final calls = _Tile(
        icon: Icons.phone_missed_outlined,
        color: const Color(0xFFA855F7),
        title: 'Call follow-up',
        badge: exLoading
            ? null
            : !c.exotelConnected.value
            ? const NotifyBadge('Not connected', tone: BadgeTone.amber)
            : draft.callEnabled && waOn
            ? const NotifyBadge('On', tone: BadgeTone.green)
            : const NotifyBadge('Off'),
        text: !exLoading && !c.exotelConnected.value
            ? 'Connect Exotel under Integrations to message callers after a missed call.'
            : 'Message callers on WhatsApp when their call is missed, busy or not answered.',
      );

      final tiles = [whatsapp, email, if (inPlan) calls];

      return LayoutBuilder(
        builder: (context, box) {
          final perRow = box.maxWidth >= 900
              ? 3
              : box.maxWidth >= 560
              ? 2
              : 1;
          final width = (box.maxWidth - 12 * (perRow - 1)) / perRow;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [for (final t in tiles) SizedBox(width: width, child: t)],
          );
        },
      );
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
    this.badge,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String text;
  final Widget? badge;
  final Widget? action;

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
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const Spacer(),
              ?action,
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (badge != null) ...[const SizedBox(width: 8), badge!],
            ],
          ),
          const SizedBox(height: 3),
          Text(
            text,
            style: TextStyle(color: p.subText, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
