// ============================================================
// ACCOUNT CARD  (web: Channels/Whatsapp/components/AccountCard.jsx)
//
// One card (web shows the phone inside the account card):
//   top    : green banner - verified name, phone number, quality pill,
//            "Messaging on / off" (Cloud API + LIVE = on, same as web)
//   tiles  : Account name, WABA ID (copy), Business ID (copy),
//            Account mode, Cloud API
// Data: controller.info.
// ============================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_setting_controller.dart';
import 'wa_ui.dart';

class WhatsappAccountCard extends StatelessWidget {
  const WhatsappAccountCard({super.key, required this.controller});

  final WhatsappSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: p.softCard,
      child: Obx(() {
        final info = controller.info.value;

        // Same as web: messages go only when Cloud API + LIVE
        final isCloudApi = info.platform.toUpperCase() == 'CLOUD_API';
        final isLive = info.accountMode.toUpperCase() == 'LIVE';
        final connected = isCloudApi && isLive;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- banner ----------
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF008069), Color(0xFF25D366)],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.chat_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info.verifiedName.isEmpty
                              ? info.accountName
                              : info.verifiedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        SelectableText(
                          info.phoneNumber,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          connected
                              ? Icons.check_circle_rounded
                              : Icons.pause_circle_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          connected ? 'Messaging on' : 'Messaging off',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ---------- details ----------
            Padding(
              padding: const EdgeInsets.all(14),
              child: LayoutBuilder(
                builder: (context, box) {
                  final cols = box.maxWidth >= 420 ? 2 : 1;
                  final w = (box.maxWidth - 10 * (cols - 1)) / cols;

                  final tiles = [
                    WaInfoTile(label: 'Account name', value: info.accountName),
                    WaInfoTile(
                      label: 'Quality rating',
                      value: info.qualityRating,
                      valueWidget: Align(
                        alignment: Alignment.centerLeft,
                        child: WaPill(
                          label: info.qualityRating,
                          color: WaColors.status(info.qualityRating),
                        ),
                      ),
                    ),
                    WaInfoTile(
                      label: 'WABA ID',
                      value: info.wabaId,
                      copy: true,
                    ),
                    WaInfoTile(
                      label: 'Business ID',
                      value: info.businessId,
                      copy: true,
                    ),
                    WaInfoTile(
                      label: 'Account mode',
                      value: info.accountMode,
                      valueWidget: Align(
                        alignment: Alignment.centerLeft,
                        child: WaPill(
                          label: info.accountMode,
                          color: isLive ? WaColors.green : WaColors.amber,
                        ),
                      ),
                    ),
                    WaInfoTile(
                      label: 'Cloud API',
                      value: isCloudApi ? 'Connected' : 'Not connected',
                      valueWidget: Align(
                        alignment: Alignment.centerLeft,
                        child: WaPill(
                          label: isCloudApi ? 'Connected' : 'Not connected',
                          color: isCloudApi ? WaColors.green : WaColors.red,
                        ),
                      ),
                    ),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final t in tiles) SizedBox(width: w, child: t),
                        ],
                      ),
                      if (!isCloudApi) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Messages need the Cloud API. Connect it in Meta Business.',
                          style: TextStyle(color: WaColors.red, fontSize: 12),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}
