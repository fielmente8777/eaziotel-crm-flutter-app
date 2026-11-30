// ============================================================
// SEND NOTIFICATION (owner only) - state
// Write -> picture (optional) -> link (optional) -> everyone or chosen
// people -> send; plus what was sent before.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../models/push_broadcast_models.dart';
import '../services/push_broadcast_service.dart';

class PushBroadcastController extends GetxController {
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.eazotel.app';
  static const titleMax = 80;
  static const bodyMax = 300;

  final title = TextEditingController();
  final body = TextEditingController();
  final link = TextEditingController();
  final search = TextEditingController();

  /// typed text, for the live preview
  final titleText = ''.obs;
  final bodyText = ''.obs;
  final linkText = ''.obs;

  // ---------- picture ----------
  final imagePath = RxnString();
  final imageUrl = ''.obs;
  final isUploading = false.obs;

  // ---------- who ----------
  final audience = PushAudience.all.obs;
  final audienceData = const PushAudienceData().obs;
  final isAudienceLoading = false.obs;
  final audienceError = RxnString();
  final selected = <String>{}.obs;
  final query = ''.obs;

  // ---------- send + history ----------
  final isSending = false.obs;
  final history = <PushBroadcast>[].obs;
  final isHistoryLoading = false.obs;
  final historyError = RxnString();

  @override
  void onInit() {
    super.onInit();
    title.addListener(() => titleText.value = title.text);
    body.addListener(() => bodyText.value = body.text);
    link.addListener(() => linkText.value = link.text.trim());
    search.addListener(() => query.value = search.text);
    loadAudience();
    loadHistory();
  }

  @override
  void onClose() {
    for (final c in [title, body, link, search]) {
      c.dispose();
    }
    super.onClose();
  }

  List<AudienceUser> get visibleUsers =>
      audienceData.value.users.where((u) => u.matches(query.value)).toList();

  /// phones the chosen people have
  int get selectedDevices => audienceData.value.users
      .where((u) => selected.contains(u.email))
      .fold(0, (n, u) => n + u.devices);

  bool get canSend =>
      !isSending.value &&
      !isUploading.value &&
      titleText.value.trim().isNotEmpty &&
      bodyText.value.trim().isNotEmpty &&
      (audience.value == PushAudience.all || selected.isNotEmpty);

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> loadAudience() async {
    isAudienceLoading.value = true;
    audienceError.value = null;
    try {
      audienceData.value = await PushBroadcastService.audience();
    } catch (e) {
      audienceError.value = PushBroadcastService.errorText(
        e,
        "Couldn't load the app users.",
      );
    } finally {
      isAudienceLoading.value = false;
    }
  }

  Future<void> loadHistory() async {
    isHistoryLoading.value = true;
    historyError.value = null;
    try {
      history.assignAll(await PushBroadcastService.history());
    } catch (e) {
      historyError.value = PushBroadcastService.errorText(
        e,
        "Couldn't load the sent notifications.",
      );
    } finally {
      isHistoryLoading.value = false;
    }
  }

  // ============================================================
  // FORM
  // ============================================================

  void toggle(String email) =>
      selected.contains(email) ? selected.remove(email) : selected.add(email);

  void selectAllVisible() => selected.addAll(visibleUsers.map((u) => u.email));

  void clearSelection() => selected.clear();

  void usePlayStoreLink() {
    link.text = playStoreUrl;
    link.selection = TextSelection.collapsed(offset: link.text.length);
  }

  /// Gallery -> upload at once (the notification needs a https link)
  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1440,
    );
    if (picked == null) return;
    imagePath.value = picked.path;
    imageUrl.value = '';
    isUploading.value = true;
    try {
      final url = await PushBroadcastService.uploadImage(picked.path);
      if (imagePath.value == picked.path) imageUrl.value = url;
    } catch (e) {
      if (imagePath.value == picked.path) imagePath.value = null;
      AppSnackbar.error(
        'Picture not added',
        message: PushBroadcastService.errorText(
          e,
          'The picture could not be uploaded.',
        ),
      );
    } finally {
      isUploading.value = false;
    }
  }

  void removeImage() {
    imagePath.value = null;
    imageUrl.value = '';
  }

  /// null = fine, else what to fix
  String? problem() {
    if (titleText.value.trim().isEmpty) return 'Add a title.';
    if (bodyText.value.trim().isEmpty) return 'Write the message.';
    final url = linkText.value;
    if (url.isNotEmpty && !RegExp(r'^https://\S+$').hasMatch(url)) {
      return 'The link must start with https://';
    }
    if (audience.value == PushAudience.users && selected.isEmpty) {
      return 'Choose at least one person.';
    }
    if (isUploading.value) return 'Wait for the picture to upload.';
    return null;
  }

  /// "everyone with the app" / "3 people (5 phones)"
  String get audienceSummary {
    if (audience.value == PushAudience.all) return 'everyone with the app';
    final n = selected.length;
    final d = selectedDevices;
    return '$n ${n == 1 ? 'person' : 'people'} ($d ${d == 1 ? 'phone' : 'phones'})';
  }

  // ============================================================
  // SEND
  // ============================================================

  /// true = sent (the form is cleared)
  Future<bool> send() async {
    final issue = problem();
    if (issue != null) {
      AppSnackbar.error('Check the notification', message: issue);
      return false;
    }
    if (isSending.value) return false;
    isSending.value = true;
    try {
      final b = await PushBroadcastService.send(
        title: titleText.value.trim(),
        body: bodyText.value.trim(),
        audience: audience.value,
        emails: selected.toList(),
        imageUrl: imageUrl.value,
        url: linkText.value,
      );
      history.insert(0, b);
      AppSnackbar.success(
        'Notification sent',
        message: b.toEveryone
            ? 'It is on its way to everyone with the app.'
            : 'Delivered to ${b.sent} of ${b.devices} ${b.devices == 1 ? 'phone' : 'phones'}.',
      );
      title.clear();
      body.clear();
      link.clear();
      removeImage();
      selected.clear();
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Not sent',
        message: PushBroadcastService.errorText(
          e,
          'The notification could not be sent.',
        ),
      );
      return false;
    } finally {
      isSending.value = false;
    }
  }

  /// "Send again": the old one back in the form
  void reuse(PushBroadcast b) {
    title.text = b.title;
    body.text = b.body;
    link.text = b.url;
    imagePath.value = null;
    imageUrl.value = b.imageUrl;
    audience.value = b.audience;
    selected
      ..clear()
      ..addAll(b.emails);
  }
}
