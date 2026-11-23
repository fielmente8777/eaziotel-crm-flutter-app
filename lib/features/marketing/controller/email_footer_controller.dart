// ============================================================
// EMAIL FOOTER CONTROLLER  (web: components/Email/FooterEditorDialog.jsx)
// The footer under every campaign / newsletter: name, logo, address,
// contacts, social links, a note, colours. The unsubscribe link is always
// added by the server. Live preview from the unsaved values.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:get/get.dart';

import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailFooterController extends GetxController with EmailHotel {
  /// a short sample email above the footer, so it is seen in place
  static const _sample =
      '<table role="presentation" width="600" align="center" cellpadding="0" cellspacing="0" '
      'style="font-family:Arial,sans-serif;color:#333"><tr><td style="padding:28px 24px;font-size:15px;line-height:1.6">'
      '<p style="margin:0 0 10px;font-size:20px;font-weight:bold">Your email content</p>'
      '<p style="margin:0;color:#666">The footer below is added to every campaign and newsletter you send.</p>'
      '</td></tr></table>';

  final footer = <String, dynamic>{}.obs;
  final isCustom = false.obs;
  final isLoading = true.obs;
  final loadError = RxnString();
  final previewHtml = ''.obs;
  final previewError = RxnString();
  final isSaving = false.obs;

  /// bumps when values are reset, so text fields refill
  final version = 0.obs;

  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }

  Future<void> load() async {
    isLoading.value = true;
    loadError.value = null;
    try {
      final result = await EmailMarketingService.getFooter(hid, hotelName);
      footer.value = EmailFooter.merge(result['defaults'], result['footer']);
      isCustom.value = result['footer'] is Map;
      previewHtml.value = '${result['html'] ?? ''}';
      version.value++;
      _schedulePreview(now: true);
    } catch (e) {
      loadError.value = EmailMarketingService.errorText(
        e,
        "Couldn't load the footer.",
      );
    } finally {
      isLoading.value = false;
    }
  }

  String text(String key) => '${footer[key] ?? ''}';

  String social(String key) {
    final s = footer['socials'];
    return s is Map ? '${s[key] ?? ''}' : '';
  }

  void set(String key, dynamic value) {
    footer[key] = value;
    _schedulePreview();
  }

  void setSocial(String key, String value) {
    final s = footer['socials'] is Map
        ? Map<String, dynamic>.from(footer['socials'])
        : <String, dynamic>{};
    s[key] = value;
    footer['socials'] = s;
    _schedulePreview();
  }

  void _schedulePreview({bool now = false}) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: now ? 0 : 500), () async {
      try {
        previewHtml.value = await EmailMarketingService.render(
          hid: hid,
          html: _sample,
          hotelName: hotelName,
          footer: Map<String, dynamic>.from(footer),
        );
        previewError.value = null;
      } catch (e) {
        // e.g. a link that isn't valid yet
        previewError.value = EmailMarketingService.errorText(e, '');
      }
    });
  }

  Future<bool> save() async {
    isSaving.value = true;
    try {
      await EmailMarketingService.saveFooter(
        hid,
        hotelName,
        Map<String, dynamic>.from(footer),
      );
      isCustom.value = true;
      AppSnackbar.success(
        'Footer saved',
        message: "It's added to every email you send.",
      );
      return true;
    } catch (e) {
      previewError.value = EmailMarketingService.errorText(
        e,
        "Couldn't save the footer.",
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Back to the default footer (the saved one is deleted)
  Future<void> reset() async {
    isSaving.value = true;
    try {
      await EmailMarketingService.deleteFooter(hid);
      AppSnackbar.success('Default footer restored');
      await load();
    } catch (e) {
      AppSnackbar.error(
        'Not reset',
        message: EmailMarketingService.errorText(e, 'Please try again.'),
      );
    } finally {
      isSaving.value = false;
    }
  }
}
