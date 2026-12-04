// ============================================================
// CHANNEL CONNECT CONTROLLER
// Connect WhatsApp Business (normal or "WhatsApp Business app number") and
// Instagram (Facebook login) from the inbox. One at a time.
// Web: hooks/useWhatsAppSignup.js, InstagramDM.jsx handleConnect.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/core/viewer/viewer_session.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';

import '../services/channel_connect_service.dart';

/// What is being connected right now
enum ConnectBusy { whatsapp, whatsappApp, instagram, instagramOther }

class ChannelConnectController extends GetxController {
  static ChannelConnectController get to =>
      Get.isRegistered<ChannelConnectController>()
      ? Get.find<ChannelConnectController>()
      : Get.put(ChannelConnectController(), permanent: true);

  final busy = Rxn<ConnectBusy>();

  /// after coming back from Meta: "checking whether it is connected"
  final checking = false.obs;

  String get _ndid {
    if (!Get.isRegistered<DashboardController>()) return '';
    return Get.find<DashboardController>().user.value?.profile.ndid ?? '';
  }

  bool _blocked(String hid) {
    if (busy.value != null) return true;
    if (ViewerSession.active) {
      AppSnackbar.info(
        'View-only login',
        message: 'Ask the account owner to connect this channel.',
      );
      return true;
    }
    if (hid.isEmpty || _ndid.isEmpty) {
      AppSnackbar.error('Pick a property first');
      return true;
    }
    return false;
  }

  // ============================================================
  // WHATSAPP
  // ============================================================

  /// [reload] loads the integration again and says whether it is connected.
  Future<void> connectWhatsapp({
    required String hid,
    required Future<bool> Function() reload,
    bool businessApp = false,
  }) async {
    if (_blocked(hid)) return;
    busy.value = businessApp ? ConnectBusy.whatsappApp : ConnectBusy.whatsapp;
    try {
      final url = await ChannelConnectService.whatsappSignupUrl(
        hid: hid,
        ndid: _ndid,
        businessApp: businessApp,
      );
      final opened = await ChannelConnectService.openAndWaitForReturn(url);
      if (!opened) {
        AppSnackbar.error(
          "Couldn't open Meta",
          message: 'Please check that a browser is installed and try again.',
        );
        return;
      }
      final connected = await _check(reload);
      if (connected) {
        AppSnackbar.success(
          'WhatsApp connected',
          message: businessApp
              ? 'Your WhatsApp Business app keeps working on your phone.'
              : 'You can now chat with guests here.',
        );
      } else {
        AppSnackbar.info(
          'WhatsApp not connected yet',
          message:
              'The signup was closed before it finished. Tap Connect to try again.',
        );
      }
    } catch (e) {
      AppSnackbar.error(
        "Couldn't start the WhatsApp connection",
        message: errorText(e),
      );
    } finally {
      busy.value = null;
    }
  }

  // ============================================================
  // INSTAGRAM
  // ============================================================

  /// [freshAccount] = sign in with another Facebook account (private tab,
  /// the phone's saved Facebook login is not used)
  Future<void> connectInstagram({
    required String hid,
    required Future<bool> Function() reload,
    bool freshAccount = false,
  }) async {
    if (_blocked(hid)) return;
    busy.value = freshAccount
        ? ConnectBusy.instagramOther
        : ConnectBusy.instagram;
    try {
      final url = await ChannelConnectService.instagramAuthUrl(
        hid: hid,
        ndid: _ndid,
      );
      final finished = await ChannelConnectService.loginWithMeta(
        url,
        freshAccount: freshAccount,
      );
      final connected = await _check(reload);
      if (connected) {
        AppSnackbar.success(
          'Instagram connected',
          message: 'Guest DMs will show up here.',
        );
      } else if (finished) {
        // Facebook saved, but no Instagram account came with it
        AppSnackbar.info(
          'No Instagram account picked',
          message:
              'Facebook is connected, but no Instagram account was ticked. Tap '
              'Connect again, choose "Edit settings" and tick your Instagram account.',
        );
      } else {
        AppSnackbar.info(
          'Instagram not connected yet',
          message:
              'In the Meta window, tick your Page and its Instagram account, then finish.',
        );
      }
    } catch (e) {
      AppSnackbar.error(
        "Couldn't start the Facebook connection",
        message: errorText(e),
      );
    } finally {
      busy.value = null;
    }
  }

  /// Meta's last page shows only after gian saved the account, but a user
  /// who closes the tab fast may beat it: one more look after 3 s.
  Future<bool> _check(Future<bool> Function() reload) async {
    checking.value = true;
    try {
      if (await reload()) return true;
      await Future<void>.delayed(const Duration(seconds: 3));
      return await reload();
    } catch (_) {
      return false;
    } finally {
      checking.value = false;
    }
  }
}
