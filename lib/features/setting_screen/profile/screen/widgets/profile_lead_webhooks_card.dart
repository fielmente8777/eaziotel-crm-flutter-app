// ============================================================
// LEAD WEBHOOKS CARD (web: pages/Setting/components/LeadWebhooks.jsx)
//
// One block per source (website form, Google Ads, WordPress, Webflow):
// what to do + values with a copy button. Hidden when there is no ndid.
// ============================================================

import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../../whatsapp/screen/widgets/wa_ui.dart';
import '../../controller/profile_setting_controller.dart';
import '../../models/lead_webhook.dart';

class SettingLeadWebhooksCard extends StatelessWidget {
  const SettingLeadWebhooksCard({super.key, required this.controller});

  final ProfileSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final profile = controller.profile;
      final ndid = profile?.ndid ?? '';
      if (ndid.isEmpty) return const SizedBox.shrink();

      final webhooks = LeadWebhook.build(
        ndid: ndid,
        hid: controller.currentHotelId,
        domain: profile?.domain ?? '',
      );

      return SettingSectionCard(
        icon: Icons.webhook_rounded,
        title: 'Lead webhooks',
        subtitle:
            'Connect your forms and ads so new enquiries arrive in Leads '
            'automatically.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < webhooks.length; i++) ...[
              if (i > 0) Divider(height: 28, color: p.border),
              _WebhookBlock(webhook: webhooks[i]),
            ],
            const SizedBox(height: 14),
            Text(
              'Keep these values private: anyone with them can send leads to '
              'your account.',
              style: TextStyle(color: p.subText, fontSize: 12),
            ),
          ],
        ),
      );
    });
  }
}

class _WebhookBlock extends StatelessWidget {
  const _WebhookBlock({required this.webhook});

  final LeadWebhook webhook;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final note = webhook.note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.inner,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(webhook.icon, size: 17, color: p.subText),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    webhook.title,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    webhook.description,
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: TAppColors.warning.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        note,
                        style: const TextStyle(
                          color: TAppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final field in webhook.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: WaInfoTile(
              label: field.label,
              value: field.value,
              copy: true,
            ),
          ),
      ],
    );
  }
}
