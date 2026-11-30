// ============================================================
// NOTIFICATION SETTING CONTROLLER
// (web: Settings/Notification/hooks/useNotificationSettings.js)
// Settings load into a draft; changes stay there until Save.
// The WhatsApp switch is the exception: it saves at once.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/whatsapp/models/whatsappTemaplateModle.dart';
import 'package:eazotel/features/whatsapp/services/whatsappTemplate.dart';
import 'package:get/get.dart';

import '../../integration/services/integration_setting_service.dart';
import '../../whatsapp/services/whatsapp_setting_service.dart';
import '../models/notification_recipient.dart';
import '../models/notification_settings.dart';
import '../models/template_meta.dart';
import '../services/notification_setting_service.dart';

class NotificationSettingController extends GetxController {
  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  String get hid => dashboard.selectedHotelId.value;

  // ============================================================
  // STATE
  // ============================================================

  final isLoading = true.obs;
  final error = RxnString();
  final isSaving = false.obs;

  final saved = Rxn<NotificationSettings>();
  final draft = Rxn<NotificationSettings>();

  /// WhatsApp account
  final whatsappLoading = true.obs;
  final whatsappEnabled = false.obs;
  final phoneNumberId = ''.obs;
  final templates = <WhatsappTemplate>[].obs;

  /// Exotel (missed-call follow-up needs it)
  final exotelLoading = true.obs;
  final exotelConnected = false.obs;

  Worker? _hotelWorker;
  int _loadId = 0;

  bool get whatsappInPlan =>
      dashboard.user.value?.subscriptionDetails.appAccess.whatsapp ?? true;
  bool get whatsappConnected => phoneNumberId.value.isNotEmpty;
  bool get isDirty =>
      draft.value != null &&
      saved.value != null &&
      draft.value!.signature != saved.value!.signature;

  @override
  void onInit() {
    super.onInit();
    load();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) => load());
  }

  @override
  void onClose() {
    _hotelWorker?.dispose();
    super.onClose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> load() async {
    final id = ++_loadId;
    if (hid.isEmpty) {
      error.value = 'No hotel selected.';
      isLoading.value = false;
      return;
    }

    isLoading.value = draft.value == null;
    error.value = null;

    // the rest loads alongside; the page only waits for the settings
    _loadWhatsapp(id);
    _loadExotel(id);
    if (dashboard.userNameResponse.value == null) {
      dashboard.getUserDetails();
    }

    try {
      final settings = await NotificationSettingService.getSettings(hid);
      if (id != _loadId) return;
      saved.value = settings;
      draft.value = settings;
    } catch (e) {
      if (id != _loadId) return;
      error.value = NotificationSettingService.errorText(
        e,
        'Could not load the notification settings.',
      );
    } finally {
      if (id == _loadId) isLoading.value = false;
    }
  }

  Future<void> _loadWhatsapp(int id) async {
    if (!whatsappInPlan) {
      whatsappLoading.value = false;
      return;
    }
    whatsappLoading.value = true;
    try {
      final details = await WhatsappSettingService.getAccountDetails(hid: hid);
      final notification = details['notification'];
      final phone = details['phoneNumber'];
      if (id != _loadId) return;
      whatsappEnabled.value =
          notification is Map && notification['enable'] == true;
      phoneNumberId.value = phone is Map ? '${phone['id'] ?? ''}' : '';
    } catch (_) {
      if (id == _loadId) phoneNumberId.value = '';
    }
    try {
      final response = await WhatsappTemaplate.getWhatsappTemplates(hid: hid);
      if (id != _loadId) return;
      templates.assignAll(
        (response.result?.docs?.data ?? []).where(
          (t) => (t.name ?? '').isNotEmpty,
        ),
      );
    } catch (_) {}
    if (id == _loadId) whatsappLoading.value = false;
  }

  Future<void> _loadExotel(int id) async {
    exotelLoading.value = true;
    try {
      final docs = await IntegrationSettingService.getIntegrations(hid: hid);
      if (id == _loadId) exotelConnected.value = docs['exotel'] == true;
    } catch (_) {
      if (id == _loadId) exotelConnected.value = false;
    }
    if (id == _loadId) exotelLoading.value = false;
  }

  // ============================================================
  // TEAM (who can receive alerts)
  // ============================================================

  List<NotificationRecipient> recipients(AlertChannel channel) {
    final users = dashboard.userNameResponse.value?.data ?? [];
    return users
        .map(NotificationRecipient.fromUser)
        .where(
          (r) => channel == AlertChannel.phone
              ? r.phone.isNotEmpty
              : r.email.isNotEmpty,
        )
        .toList();
  }

  /// Member's name for a saved number / email, else the value itself
  String labelOf(String value, AlertChannel channel) {
    final match = recipients(channel).firstWhereOrNull(
      (r) =>
          channel == AlertChannel.phone ? r.hasPhone(value) : r.hasEmail(value),
    );
    return match?.name ?? value;
  }

  // ============================================================
  // EDIT (draft only)
  // ============================================================

  void setSourceOn(String source, AlertChannel channel, bool on) {
    final d = draft.value;
    if (d == null) return;
    draft.value = d.withSource(source, d.source(source).withOn(channel, on));
  }

  void setSourcePeople(String source, AlertChannel channel, List<String> v) {
    final d = draft.value;
    if (d == null) return;
    draft.value = d.withSource(source, d.source(source).withPeople(channel, v));
  }

  void setCallEnabled(bool on) =>
      draft.value = draft.value?.copyWith(callEnabled: on);

  void setCallTemplate(String status, String name) {
    final d = draft.value;
    final template = templates.firstWhereOrNull((t) => t.name == name);
    if (d == null || template == null) return;
    draft.value = d.withCall(
      status,
      d.calls[status]!.withTemplate(name, templateMetaOf(template)),
    );
  }

  WhatsappTemplate? templateNamed(String name) =>
      templates.firstWhereOrNull((t) => t.name == name);

  void discard() => draft.value = saved.value;

  // ============================================================
  // SAVE
  // ============================================================

  Future<void> save() async {
    final d = draft.value;
    if (d == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await NotificationSettingService.saveSettings(hid, d);
      saved.value = d;
      AppSnackbar.success('Notification settings saved');
    } catch (e) {
      AppSnackbar.error(
        'Not saved',
        message: NotificationSettingService.errorText(
          e,
          'Could not save the notification settings.',
        ),
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Saves at once; goes back if the server says no
  Future<void> toggleWhatsapp(bool enable) async {
    if (!whatsappConnected) return;
    final before = whatsappEnabled.value;
    whatsappEnabled.value = enable;
    try {
      await NotificationSettingService.setWhatsappAlerts(
        phoneNumberId: phoneNumberId.value,
        enable: enable,
      );
      AppSnackbar.success(
        enable ? 'WhatsApp alerts turned on' : 'WhatsApp alerts turned off',
      );
    } catch (e) {
      whatsappEnabled.value = before;
      AppSnackbar.error(
        'Not changed',
        message: NotificationSettingService.errorText(
          e,
          'Could not change WhatsApp alerts.',
        ),
      );
    }
  }
}
