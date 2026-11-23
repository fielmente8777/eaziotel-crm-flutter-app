// ============================================================
// AMAZON SES SENDER CONTROLLER  (web: components/Email/SesSenderDialog.jsx)
// The hotel verifies its domain (3 DNS records) or one address (a link from
// Amazon) in Eazotel's Amazon SES; then campaigns go out from that address,
// fast and without "via Eazotel". The sender itself lives in
// SenderMailboxController.ses, so the chooser sees the same state.
// ============================================================

import 'dart:async';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/email_address.dart';
import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';
import 'sender_mailbox_controller.dart';

class SesSenderController extends GetxController with EmailHotel {
  /// how often a waiting sender is checked while the page is open (web 30 s)
  static const pollEvery = Duration(seconds: 30);

  SenderMailboxController get parent => Get.find<SenderMailboxController>();
  Rxn<SesSender> get ses => parent.ses;

  /// the form (no sender yet, or "Change domain / address")
  final editing = false.obs;
  final kind = 'domain'.obs;
  final domain = TextEditingController();
  final fromEmail = TextEditingController();
  final displayName = TextEditingController();

  /// "Change From" box of a verified sender
  final editingFrom = false.obs;
  final editFromEmail = TextEditingController();
  final editDisplayName = TextEditingController();

  final isSaving = false.obs;
  final isChecking = false.obs;
  final isTesting = false.obs;
  final error = RxnString();

  /// bumps on typing so the hint under From follows the domain
  final typed = 0.obs;

  Timer? _poll;
  final _workers = <Worker>[];

  @override
  void onInit() {
    super.onInit();
    for (final c in [domain, fromEmail]) {
      c.addListener(() => typed.value++);
    }
    _workers.addAll([
      ever(ses, (_) => _syncPoll()),
      ever(editing, (_) => _syncPoll()),
      ever(parent.method, (_) => _syncPoll()),
    ]);
    _syncPoll();
  }

  @override
  void onClose() {
    _poll?.cancel();
    for (final w in _workers) {
      w.dispose();
    }
    for (final c in [
      domain,
      fromEmail,
      displayName,
      editFromEmail,
      editDisplayName,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  /// Polls Amazon only while this page shows a sender that is still waiting
  void _syncPoll() {
    final s = ses.value;
    final on =
        parent.method.value == SendMethod.ses &&
        s != null &&
        s.waiting &&
        !editing.value;
    if (!on) {
      _poll?.cancel();
      _poll = null;
    } else {
      _poll ??= Timer.periodic(pollEvery, (_) => _silentCheck());
    }
  }

  Future<void> _silentCheck() async {
    if (isChecking.value) return;
    try {
      final next = await EmailMarketingService.checkSes(hid);
      if (!isClosed && next != null) parent.setSes(next);
    } catch (_) {
      // try again next time
    }
  }

  static String domainOf(String value) {
    final v = value.trim().toLowerCase();
    final at = v.lastIndexOf('@');
    return (at >= 0 ? v.substring(at + 1) : v)
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'^www\.'), '')
        .split('/')
        .first;
  }

  /// the domain the From address must end with (domain kind)
  String get domainGuess {
    typed.value; // listen
    return domainOf(
      kind.value == 'domain' && domain.text.trim().isNotEmpty
          ? domain.text
          : fromEmail.text,
    );
  }

  // ============================================================
  // FORM
  // ============================================================

  void openForm() {
    final s = ses.value;
    error.value = null;
    kind.value = s?.kind ?? 'domain';
    domain.text = s?.isDomain == true ? s!.domain : '';
    fromEmail.text = s?.fromEmail ?? '';
    displayName.text = s?.displayName ?? '';
    editing.value = true;
  }

  void cancelForm() {
    error.value = null;
    editing.value = false;
  }

  void setKind(String value) {
    error.value = null;
    kind.value = value;
  }

  Future<void> start() async {
    error.value = null;
    final from = normalizeEmail(fromEmail.text);
    final isDomain = kind.value == 'domain';
    final dom = domainOf(
      isDomain && domain.text.trim().isNotEmpty ? domain.text : from,
    );
    if (isDomain && !RegExp(r'^[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(dom)) {
      error.value = 'Enter your domain, like yourhotel.com.';
      return;
    }
    if (!isValidEmail(from)) {
      error.value = 'Enter the address guests will see in From.';
      return;
    }
    fromEmail.text = from;
    isSaving.value = true;
    try {
      final s = await EmailMarketingService.startSes(
        hid,
        kind: kind.value,
        domain: isDomain ? dom : null,
        fromEmail: from,
        displayName: displayName.text.trim(),
      );
      parent.setSes(s);
      editing.value = false;
      AppSnackbar.success(
        s?.verified == true ? 'Verified' : 'Added',
        message: s?.verified == true
            ? 'Campaigns now go out from ${s!.fromEmail}.'
            : isDomain
            ? 'Now add the DNS records shown.'
            : 'Amazon sent a verification link to $from.',
      );
    } catch (e) {
      error.value = EmailMarketingService.errorText(
        e,
        'Could not add it to Amazon. Please try again.',
      );
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // CHECK / CHANGE FROM / TEST / STOP
  // ============================================================

  Future<void> checkNow() async {
    isChecking.value = true;
    try {
      final s = await EmailMarketingService.checkSes(hid);
      parent.setSes(s);
      final waitingForVia = s?.showVia == true;
      if (s?.verified == true && !waitingForVia) {
        AppSnackbar.success(
          'Verified',
          message: s!.signing
              ? 'Campaigns go out through Amazon, signed with ${s.domain}.'
              : 'Campaigns now go out through Amazon.',
        );
      } else {
        AppSnackbar.info(
          waitingForVia ? 'Still sending fine' : 'Not verified yet',
          message: waitingForVia
              ? 'The "via" goes away once Amazon finds the records (a few minutes after adding them).'
              : 'Amazon can take a few minutes after the records are added.',
        );
      }
    } catch (e) {
      AppSnackbar.error(
        'Check failed',
        message: EmailMarketingService.errorText(e, 'Please try again.'),
      );
    } finally {
      isChecking.value = false;
    }
  }

  void openChangeFrom() {
    final s = ses.value;
    if (s == null) return;
    error.value = null;
    editFromEmail.text = s.fromEmail;
    editDisplayName.text = s.displayName;
    editingFrom.value = true;
  }

  void cancelChangeFrom() {
    error.value = null;
    editingFrom.value = false;
  }

  Future<void> saveFrom() async {
    error.value = null;
    final s = ses.value;
    if (s == null) return;
    final from = normalizeEmail(editFromEmail.text);
    if (s.isDomain && !isValidEmail(from)) {
      error.value = 'Enter a valid From address.';
      return;
    }
    isSaving.value = true;
    try {
      final next = await EmailMarketingService.updateSes(
        hid,
        fromEmail: s.isDomain ? from : null,
        displayName: editDisplayName.text.trim(),
      );
      if (next != null) parent.setSes(next);
      editingFrom.value = false;
      AppSnackbar.success('Saved');
    } catch (e) {
      error.value = EmailMarketingService.errorText(
        e,
        'Could not save. Please try again.',
      );
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> sendTest() async {
    isTesting.value = true;
    try {
      final to = await EmailMarketingService.testMailbox(hid);
      AppSnackbar.success('Test email sent', message: 'To $to through Amazon.');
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

  Future<bool> stop() async {
    try {
      await EmailMarketingService.deleteSes(hid);
      parent.setSes(null);
      editingFrom.value = false;
      parent.method.value = SendMethod.choose;
      AppSnackbar.success('Stopped sending through Amazon');
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Not stopped',
        message: EmailMarketingService.errorText(e, 'Please try again.'),
      );
      return false;
    }
  }
}
