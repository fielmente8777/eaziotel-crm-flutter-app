// ============================================================
// PROFILE SETTING TAB  (Settings > Profile)
//
// Cards stacked (all in the widgets/ folder):
//   1. profile_card                 : user / organization / contact
//   2. profile_hotels_card          : list of hotels
//   3. profile_marketing_email_card : sender of email campaigns
//   4. profile_urls_card            : landing pages + websites
//   5. profile_lead_webhooks_card   : URLs + keys for forms and ads
//   6. profile_password_card        : password badalna
// Theme (Appearance) and Log out moved to the Settings menu
// (SettingTab.appearance, SettingLogoutRow in screen/widgets/setting_menu.dart).
// ============================================================

import 'package:eazotel/utils/res/t_responsive_builder.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/profile_setting_controller.dart';
import 'widgets/profile_hotels_card.dart';
import 'widgets/profile_lead_webhooks_card.dart';
import 'widgets/profile_marketing_email_card.dart';
import 'widgets/profile_password_card.dart';
import 'widgets/profile_card.dart';
import 'widgets/profile_urls_card.dart';

/// Profile tab: all four cards stacked
class ProfileSettingTab extends StatelessWidget {
  const ProfileSettingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProfileSettingController());

    return TResponsiveBuilder(
      builder: (context, r) {
        final gap = r.gap + 6;

        return SingleChildScrollView(
          padding: EdgeInsets.all(r.pagePadding),
          child: TCenteredContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingProfileCard(controller: controller, r: r),
                SizedBox(height: gap),
                SettingHotelsCard(controller: controller, r: r),
                SizedBox(height: gap),
                SettingMarketingEmailCard(controller: controller),
                SizedBox(height: gap),
                SettingUrlsCard(controller: controller, r: r),
                SizedBox(height: gap),
                SettingLeadWebhooksCard(controller: controller),
                SizedBox(height: gap),
                SettingPasswordCard(controller: controller),
                SizedBox(height: gap + 8),
              ],
            ),
          ),
        );
      },
    );
  }
}
