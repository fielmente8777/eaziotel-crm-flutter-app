// ============================================================
// UNDO / SEND NOW  (web: UndoSendBar.jsx, CampaignRunControl.jsx scheduled)
// Used by the bar after Send, the campaign card and the campaign page.
// Undo -> the email opens again in compose (EmailMarketingController.reopen,
// like web announceUndone).
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/email_undo.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailUndoActions {
  EmailUndoActions._();

  /// the app's own copy of each email sent in this run (campaign id -> copy)
  static final _kept = <String, EmailRestore>{};

  static void keep(String campaignId, EmailRestore restore) {
    if (_kept.length > 20) _kept.remove(_kept.keys.first);
    _kept[campaignId] = restore;
  }

  /// true when it was undone (and the compose opens again)
  static Future<bool> undo(String hid, String campaignId) async {
    try {
      final server = await EmailMarketingService.undoCampaign(hid, campaignId);
      final restore =
          _kept.remove(campaignId) ?? EmailRestore.fromServer(server);
      AppSnackbar.success(
        'Not sent',
        message: 'Your email is open again to change.',
      );
      if (Get.isRegistered<EmailMarketingController>()) {
        Get.find<EmailMarketingController>().reopen(restore, campaignId);
      }
      return true;
    } catch (e) {
      AppSnackbar.error(
        "Couldn't undo",
        message: EmailMarketingService.errorText(
          e,
          'Sending has already started. Use Stop to stop the rest.',
        ),
      );
      _refresh();
      return false;
    }
  }

  static Future<bool> sendNow(String hid, String campaignId) async {
    try {
      await EmailMarketingService.sendCampaignNow(hid, campaignId);
      _kept.remove(campaignId);
      AppSnackbar.success('Sending now');
      _refresh();
      return true;
    } catch (e) {
      AppSnackbar.error(
        "Couldn't send now",
        message: EmailMarketingService.errorText(e, 'Refresh and try again.'),
      );
      _refresh();
      return false;
    }
  }

  static void _refresh() {
    if (Get.isRegistered<EmailMarketingController>()) {
      Get.find<EmailMarketingController>().load(quiet: true);
    }
  }
}
