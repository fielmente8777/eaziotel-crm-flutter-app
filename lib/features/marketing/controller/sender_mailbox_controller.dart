// ============================================================
// SENDER MAILBOX CONTROLLER  (web: components/Email/SenderMailboxDialog.jsx)
// Campaigns and newsletters go out from the hotel's own mailbox.
// Step 1: type the email -> gian finds the provider and fills the servers.
// Step 2: password (+ name, Sent copy, servers). gian logs in before saving.
// Also holds the Amazon SES sender (ses_sender_controller.dart) and which
// way the hotel chose: Amazon or its own mail server.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/email_address.dart';
import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

enum MailboxStep { view, email, details }

/// choose = the two options, ses = Amazon, smtp = own mail server
enum SendMethod { choose, ses, smtp }

class SenderMailboxController extends GetxController with EmailHotel {
  final mailbox = Rxn<SenderMailbox>();
  final ses = Rxn<SesSender>();

  /// 'ses' | 'mailbox' | 'eazotel': how campaigns go out right now
  final active = 'eazotel'.obs;
  final method = SendMethod.choose.obs;
  final presets = <MailboxPreset>[].obs;
  final isLoading = true.obs;
  final loadError = RxnString();

  final step = MailboxStep.email.obs;
  final presetId = 'other'.obs;
  final detected = Rxn<MailboxPreset>();
  final showServers = false.obs;
  final saveToSent = true.obs;
  final hidePassword = true.obs;

  final isDetecting = false.obs;
  final isSaving = false.obs;
  final isTesting = false.obs;
  final error = RxnString();

  final email = TextEditingController();
  final password = TextEditingController();
  final displayName = TextEditingController();
  final username = TextEditingController();
  final smtpHost = TextEditingController();
  final smtpPort = TextEditingController(text: '465');
  final imapHost = TextEditingController();
  final imapPort = TextEditingController(text: '993');

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    for (final c in [
      email,
      password,
      displayName,
      username,
      smtpHost,
      smtpPort,
      imapHost,
      imapPort,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  Future<void> load() async {
    isLoading.value = true;
    loadError.value = null;
    try {
      final res = await EmailMarketingService.getMailbox(hid);
      mailbox.value = res.mailbox;
      ses.value = res.ses;
      active.value = res.active;
      presets.assignAll(res.presets);
      res.mailbox == null ? startNew() : _fillFrom(res.mailbox!);
      method.value = res.ses != null
          ? SendMethod.ses
          : res.mailbox != null
          ? SendMethod.smtp
          : SendMethod.choose;
    } catch (e) {
      loadError.value = EmailMarketingService.errorText(
        e,
        "Couldn't load your sending mailbox.",
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Amazon changed (started, verified, stopped): keep [active] in step
  void setSes(SesSender? next) {
    ses.value = next;
    active.value = next?.verified == true
        ? 'ses'
        : mailbox.value != null
        ? 'mailbox'
        : 'eazotel';
  }

  MailboxPreset? get preset =>
      presets.firstWhereOrNull((p) => p.id == presetId.value);

  /// the usual providers, plus the one found for this address
  List<MailboxPreset> get choices =>
      presets.where((p) => p.featured || p.id == presetId.value).toList();

  /// the provider files sent mail in Sent by itself
  bool get providerSavesSent =>
      detected.value?.autoSavesSent ?? preset?.autoSavesSent ?? false;

  String get passwordHint => (detected.value?.passwordHint.isNotEmpty ?? false)
      ? detected.value!.passwordHint
      : preset?.passwordHint ?? '';

  /// e.g. "One.com"; null = not recognised
  String? get providerName {
    final d = detected.value;
    if (d != null && d.known) return d.label;
    if (presetId.value != 'other') return preset?.label;
    return null;
  }

  void _setServers(MailServer smtp, MailServer imap) {
    smtpHost.text = smtp.host;
    smtpPort.text = '${smtp.port == 0 ? 465 : smtp.port}';
    imapHost.text = imap.host;
    imapPort.text = '${imap.port == 0 ? 993 : imap.port}';
  }

  void _fillFrom(SenderMailbox box) {
    final match = presets.firstWhereOrNull(
      (p) => p.id != 'other' && p.smtp.host == box.smtp.host,
    );
    presetId.value = match?.id ?? 'other';
    detected.value = null;
    showServers.value = match == null;
    email.text = box.email;
    password.clear();
    displayName.text = box.displayName;
    username.text = box.username == box.email ? '' : box.username;
    _setServers(box.smtp, box.imap);
    saveToSent.value = box.saveToSent;
    step.value = MailboxStep.view;
  }

  void startNew() {
    presetId.value = 'other';
    detected.value = null;
    showServers.value = false;
    for (final c in [email, password, displayName, username]) {
      c.clear();
    }
    _setServers(const MailServer(), const MailServer());
    saveToSent.value = true;
    error.value = null;
    step.value = MailboxStep.email;
  }

  void edit() {
    error.value = null;
    step.value = MailboxStep.details;
  }

  void cancelEdit() {
    error.value = null;
    final box = mailbox.value;
    box != null ? _fillFrom(box) : step.value = MailboxStep.email;
  }

  void pickPreset(String id) {
    final next = presets.firstWhereOrNull((p) => p.id == id);
    presetId.value = id;
    detected.value = null;
    showServers.value = true;
    if (next != null) _setServers(next.smtp, next.imap);
  }

  // ============================================================
  // STEP 1 -> 2: find the provider from the address
  // ============================================================

  Future<void> findProvider() async {
    error.value = null;
    final address = normalizeEmail(email.text);
    if (!isValidEmail(address)) {
      error.value = 'Enter the email address you want to send from.';
      return;
    }
    email.text = address;
    isDetecting.value = true;
    try {
      final found = await EmailMarketingService.detectMailbox(hid, address);
      if (found != null) {
        presetId.value = found.id.isEmpty ? 'other' : found.id;
        detected.value = found;
        _setServers(found.smtp, found.imap);
        // not recognised: open the servers so they can be checked
        showServers.value = !found.known;
      } else {
        presetId.value = 'other';
        detected.value = null;
        showServers.value = true;
      }
    } catch (_) {
      // detection is a convenience: carry on with the settings open
      presetId.value = 'other';
      detected.value = null;
      showServers.value = true;
    } finally {
      isDetecting.value = false;
      step.value = MailboxStep.details;
    }
  }

  // ============================================================
  // SAVE / TEST / DISCONNECT
  // ============================================================

  Future<void> save() async {
    error.value = null;
    if (mailbox.value == null && password.text.isEmpty) {
      error.value = 'Enter the password of this mailbox.';
      return;
    }
    if (smtpHost.text.trim().isEmpty) {
      showServers.value = true;
      error.value = 'Enter the sending (SMTP) server.';
      return;
    }
    isSaving.value = true;
    try {
      final box = await EmailMarketingService.saveMailbox(hid, {
        'email': email.text.trim(),
        if (password.text.isNotEmpty) 'password': password.text,
        'displayName': displayName.text.trim(),
        'username': username.text.trim(),
        'smtp': {
          'host': smtpHost.text.trim(),
          'port': int.tryParse(smtpPort.text.trim()) ?? 465,
        },
        'imap': {
          'host': imapHost.text.trim(),
          'port': int.tryParse(imapPort.text.trim()) ?? 993,
        },
        'saveToSent': providerSavesSent ? false : saveToSent.value,
      });
      if (box != null) {
        mailbox.value = box;
        _fillFrom(box);
      }
      // gian removes the Amazon sender when a mail server is saved
      ses.value = null;
      active.value = 'mailbox';
      AppSnackbar.success(
        'Connected',
        message: 'Emails now go out from ${box?.email ?? email.text.trim()}.',
      );
    } catch (e) {
      final msg = EmailMarketingService.errorText(
        e,
        'Could not connect the mailbox.',
      );
      error.value = msg;
      // a server problem is fixed in the server settings
      if (RegExp(
        'server|port|reach|SMTP|IMAP',
        caseSensitive: false,
      ).hasMatch(msg)) {
        showServers.value = true;
      }
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> sendTest() async {
    isTesting.value = true;
    try {
      final to = await EmailMarketingService.testMailbox(hid);
      AppSnackbar.success(
        'Test email sent',
        message: 'To $to. Check its inbox and your Sent folder.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Test failed',
        message: EmailMarketingService.errorText(
          e,
          'The test email could not be sent.',
        ),
      );
    } finally {
      isTesting.value = false;
    }
  }

  Future<bool> disconnect() async {
    try {
      await EmailMarketingService.deleteMailbox(hid);
      mailbox.value = null;
      if (active.value == 'mailbox') active.value = 'eazotel';
      startNew();
      AppSnackbar.success('Mailbox disconnected');
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Not disconnected',
        message: EmailMarketingService.errorText(e, 'Please try again.'),
      );
      return false;
    }
  }
}
