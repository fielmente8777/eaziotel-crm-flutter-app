// ============================================================
// SETTING CONTROLLER
//
// Only one job: remember which section is selected (used by the web
// aside; on phones / tablets each section opens as its own page).
// Each section has its own controller in its folder.
// ============================================================

import 'package:get/get.dart';

/// Groups of the Settings menu (phone list / web aside)
enum SettingGroup {
  account('Account'),
  communication('Communication'),
  apps('Apps'),
  preferences('Preferences');

  const SettingGroup(this.label);

  final String label;
}

/// Sections of the Settings page.
/// Each section has its own feature folder (profile, whatsapp, eazbot ...).
enum SettingTab {
  profile('Profile', 'Your details, hotels, password', SettingGroup.account),
  teamManagement(
    'Team Management',
    'Users and their access',
    SettingGroup.account,
  ),
  subscription('Subscription', 'Plan, apps and payments', SettingGroup.account),
  whatsapp(
    'WhatsApp',
    'Account, templates, flows, credits',
    SettingGroup.communication,
  ),
  eazbot('Eazbot', 'Website chatbot setup', SettingGroup.communication),
  notification(
    'Notification',
    'Who gets new lead alerts',
    SettingGroup.communication,
  ),
  integration(
    'Integration',
    'Connect Google, Meta, Exotel and more',
    SettingGroup.apps,
  ),
  appearance(
    'Appearance',
    'System, light or dark theme',
    SettingGroup.preferences,
  );

  const SettingTab(this.label, this.subtitle, this.group);

  final String label;
  final String subtitle;
  final SettingGroup group;
}

class SettingController extends GetxController {
  final selectedTab = SettingTab.profile.obs;
}
