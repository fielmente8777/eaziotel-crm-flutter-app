// ============================================================
// EMAIL COMPOSE CONTROLLER  (web: components/Email/ComposeEmail.jsx,
// pages/EmailMarketing/useCampaignSender.js)
// From / To / Subject / Preview text / message or template / attachments.
// Send = typed addresses become a batch -> campaign -> send.
// ============================================================

import 'dart:io';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/email_address.dart';
import '../models/email_html.dart';
import '../models/email_models.dart';
import '../models/email_undo.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';
import 'email_undo_actions.dart';

/// A file attached to the email
typedef Attachment = ({String path, String name, int size});

/// People picked before the compose opened.
/// Leads: a batch made on the server (batchId). A file / group: the
/// addresses themselves, which go into the editable recipient list.
class ComposeAudience {
  const ComposeAudience({
    this.batchId = '',
    required this.count,
    required this.label,
    this.emails = const [],
  });

  final String batchId;
  final int count;

  /// "selected leads", "imported list", a group name
  final String label;
  final List<String> emails;
}

class EmailComposeController extends GetxController with EmailHotel {
  EmailComposeController({
    ComposeAudience? audience,
    EmailTemplate? template,
    this.restore,
  }) : audience = Rxn<ComposeAudience>(
         audience ??
             (restore != null && restore.batchId.isNotEmpty
                 ? ComposeAudience(
                     batchId: restore.batchId,
                     count: restore.batchCount,
                     label: restore.batchLabel.isEmpty
                         ? 'selected people'
                         : restore.batchLabel,
                   )
                 : null),
       ),
       template = Rxn<EmailTemplate>(
         (template ?? restore?.template)?.html.isNotEmpty == true
             ? (template ?? restore?.template)
             : null,
       );

  final Rxn<ComposeAudience> audience;
  final Rxn<EmailTemplate> template;

  /// an undone email opening again (Undo send)
  final EmailRestore? restore;

  final from = TextEditingController();
  final toDraft = TextEditingController();
  final subject = TextEditingController();
  final previewText = TextEditingController();
  final body = TextEditingController();
  final testTo = TextEditingController();

  /// every address typed or imported (one editable list)
  final toChips = <String>[].obs;

  /// where most of them came from ("imported list", a group), for the To row
  final recipientSource = RxnString();
  final attachments = <Attachment>[].obs;
  final mailbox = Rxn<SenderMailbox>();

  /// verified Amazon SES sender: it goes first (gian sendCampaignMail)
  final amazon = Rxn<SesSender>();

  /// null = the default footer
  final footerName = RxnString();
  final isSending = false.obs;
  final isTesting = false.obs;

  /// rebuild hooks for fields that are TextEditingControllers
  final subjectLength = 0.obs;

  static const maxTestAddresses = 5;

  @override
  void onInit() {
    super.onInit();
    from.text = defaultFrom;
    subject.text = template.value?.subject ?? '';
    previewText.text = template.value?.previewText ?? '';
    subjectLength.value = subject.text.length;
    subject.addListener(() => subjectLength.value = subject.text.length);
    // a file / group: its addresses join the editable list
    final a = audience.value;
    if (a != null && a.emails.isNotEmpty) {
      toChips.assignAll(a.emails.toSet());
      recipientSource.value = a.label;
      if (a.batchId.isEmpty) audience.value = null;
    }
    final r = restore;
    if (r != null) {
      if (r.fromEmail.isNotEmpty) from.text = r.fromEmail;
      if (r.subject.isNotEmpty) subject.text = r.subject;
      previewText.text = r.previewText;
      body.text = r.bodyText;
      toChips.assignAll(r.toEmails.toSet());
      attachments.assignAll(
        r.attachments.where((f) => File(f.path).existsSync()),
      );
    }
    _loadMailbox();
    _loadFooter();
  }

  @override
  void onClose() {
    for (final c in [from, toDraft, subject, previewText, body, testTo]) {
      c.dispose();
    }
    super.onClose();
  }

  Future<void> _loadMailbox() async {
    try {
      final res = await EmailMarketingService.getMailbox(hid);
      final box = res.mailbox;
      final ses = res.ses?.verified == true ? res.ses : null;
      mailbox.value = box;
      amazon.value = ses;
      // the sender: Amazon first, then a connected mailbox
      if (ses != null && ses.fromEmail.isNotEmpty) {
        from.text = ses.fromEmail;
      } else if (box != null && box.email.isNotEmpty) {
        from.text = box.email;
      }
    } catch (_) {
      // not connected: sent through Eazotel, replies come to "From"
    }
  }

  Future<void> _loadFooter() async {
    try {
      final result = await EmailMarketingService.getFooter(hid, hotelName);
      final saved = result['footer'];
      footerName.value = saved is Map
          ? ('${saved['companyName'] ?? ''}'.isNotEmpty
                ? '${saved['companyName']}'
                : 'Custom footer')
          : null;
    } catch (_) {}
  }

  void reloadMailbox() => _loadMailbox();
  void reloadFooter() => _loadFooter();

  // ============================================================
  // TO
  // ============================================================

  /// Typed text becomes chips (normalized: "Hélène@X.com" -> "helene@x.com")
  void commitTo([String? text]) {
    final found = parseEmails(text ?? toDraft.text);
    if (found.isEmpty) return;
    for (final email in found) {
      if (!toChips.contains(email)) toChips.add(email);
    }
    toDraft.clear();
  }

  void removeChip(String email) => toChips.remove(email);

  /// From the recipients page: the whole edited list
  void replaceRecipients(List<String> emails) {
    toChips.assignAll(emails.toSet());
    toDraft.clear();
    if (toChips.isEmpty) recipientSource.value = null;
  }

  List<String> get typedEmails =>
      {...toChips, ...parseEmails(toDraft.text)}.toList();

  List<String> get invalidTyped =>
      typedEmails.where((e) => !isValidEmail(e)).toList();

  int get totalRecipients =>
      (audience.value?.count ?? 0) + typedEmails.length - invalidTyped.length;

  void clearAudience() => audience.value = null;

  // ============================================================
  // TEMPLATE + ATTACHMENTS
  // ============================================================

  void useTemplate(EmailTemplate picked) {
    template.value = picked;
    if (subject.text.trim().isEmpty && picked.subject.isNotEmpty) {
      subject.text = picked.subject;
    }
    if (previewText.text.trim().isEmpty && picked.previewText.isNotEmpty) {
      previewText.text = picked.previewText;
    }
  }

  void removeTemplate() => template.value = null;

  /// The template's words into the message box, for free editing
  void editTemplateAsText() {
    final t = template.value;
    if (t == null) return;
    body.text = htmlToText(t.html);
    template.value = null;
  }

  Future<void> pickAttachments() async {
    final files = await FilePicker.pickFiles();
    for (final f in files) {
      final path = f.path;
      if (path == null || attachments.any((a) => a.path == path)) continue;
      final size = await File(path).length();
      attachments.add((path: path, name: f.name, size: size));
    }
  }

  void removeAttachment(Attachment a) => attachments.remove(a);

  // ============================================================
  // CONTENT
  // ============================================================

  String get currentHtml {
    final t = template.value;
    return t != null ? t.html : textToHtml(body.text);
  }

  bool get hasContent => template.value != null || body.text.trim().isNotEmpty;

  bool get hasDraft =>
      body.text.trim().isNotEmpty ||
      attachments.isNotEmpty ||
      (subject.text.trim().isNotEmpty &&
          subject.text != (template.value?.subject ?? ''));

  /// the email as Send would send it; null (message shown) when not ready
  ({String html, String text})? _content() {
    if (subject.text.trim().isEmpty) {
      _fail('Add a subject.');
      return null;
    }
    if (!hasContent) {
      _fail('Write your message first.');
      return null;
    }
    final html = currentHtml;
    final text = template.value != null ? htmlToText(html) : body.text.trim();
    return (html: withPreviewText(html, previewText.text), text: text);
  }

  void _fail(String message) =>
      AppSnackbar.error('Not ready', message: message);

  // ============================================================
  // TEST
  // ============================================================

  void prepareTest() {
    if (testTo.text.trim().isEmpty) {
      testTo.text = amazon.value?.fromEmail.isNotEmpty == true
          ? amazon.value!.fromEmail
          : mailbox.value?.email.isNotEmpty == true
          ? mailbox.value!.email
          : from.text.trim();
    }
  }

  /// true = sent
  Future<bool> sendTest() async {
    if (isTesting.value) return false;
    final to = parseEmails(testTo.text);
    if (to.isEmpty) {
      _fail('Enter an address to send the test to.');
      return false;
    }
    final bad = to.where((e) => !isValidEmail(e)).firstOrNull;
    if (bad != null) {
      _fail('"$bad" doesn\'t look like an email address.');
      return false;
    }
    if (to.length > maxTestAddresses) {
      _fail('Send a test to at most $maxTestAddresses addresses.');
      return false;
    }
    final content = _content();
    if (content == null) return false;
    isTesting.value = true;
    try {
      await EmailMarketingService.sendTest(
        hid: hid,
        to: to,
        subject: subject.text.trim(),
        html: content.html,
        text: content.text,
        fromName: hotelName,
        replyTo: normalizeEmail(from.text),
      );
      AppSnackbar.success(
        'Test sent',
        message: 'To ${to.join(', ')}. Check the inbox (and spam).',
      );
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Test not sent',
        message: EmailMarketingService.errorText(
          e,
          'The test email could not be sent.',
        ),
      );
      return false;
    } finally {
      isTesting.value = false;
    }
  }

  // ============================================================
  // SEND
  // ============================================================

  /// What the compose holds now, so Undo can open it again
  EmailRestore _copy(String fromEmail) {
    final a = audience.value;
    return EmailRestore(
      subject: subject.text.trim(),
      previewText: previewText.text.trim(),
      fromEmail: fromEmail,
      toEmails: typedEmails,
      bodyText: template.value == null ? body.text : '',
      template: template.value,
      batchId: a?.batchId ?? '',
      batchCount: a?.count ?? 0,
      batchLabel: a?.label ?? '',
      attachments: attachments.toList(),
    );
  }

  /// The new campaign (and when it starts), or null (reason shown)
  Future<SentEmail?> send() async {
    if (isSending.value) return null;
    final box = mailbox.value;
    // a broken mailbox only matters when Amazon is not the sender
    if (amazon.value == null && box != null && box.broken) {
      _fail(
        'Your mailbox ${box.email} needs to be reconnected before sending.',
      );
      return null;
    }
    final fromEmail = normalizeEmail(from.text);
    if (!isValidEmail(fromEmail)) {
      _fail('Enter a valid "From" email address.');
      return null;
    }
    commitTo();
    final typed = typedEmails;
    final batch = audience.value;
    if (batch == null && typed.isEmpty) {
      _fail('Add at least one recipient.');
      return null;
    }
    final bad = invalidTyped;
    if (bad.isNotEmpty) {
      _fail(
        'Check these addresses: ${bad.take(3).join(', ')}${bad.length > 3 ? '…' : ''}',
      );
      return null;
    }
    final content = _content();
    if (content == null) return null;

    isSending.value = true;
    try {
      final ids = <String>[?batch?.batchId];
      if (typed.isNotEmpty) {
        ids.add(
          (await EmailMarketingService.batchFromEmails(hid, typed)).batchId,
        );
      }
      final campaignId = await EmailMarketingService.createCampaign(
        hid: hid,
        name: subject.text.trim(),
        subject: subject.text.trim(),
        html: content.html,
        text: content.text,
        fromName: hotelName,
        fromEmail: fromEmail,
        batchIds: ids,
        attachmentPaths: [for (final a in attachments) a.path],
      );
      EmailUndoActions.keep(campaignId, _copy(fromEmail));
      final startsAt = await EmailMarketingService.sendCampaign(
        hid,
        campaignId,
      );
      final n = totalRecipients;
      // waiting: the Undo bar says it; started at once: say it here
      if (startsAt == null) {
        AppSnackbar.success(
          'Sending',
          message:
              'To $n ${n == 1 ? 'person' : 'people'}${batch != null ? ' (${batch.label})' : ''}.',
        );
      }
      return SentEmail(
        campaignId: campaignId,
        startsAt: startsAt,
        count: n,
        label: batch?.label ?? '',
      );
    } catch (e) {
      AppSnackbar.error(
        'Not sent',
        message: EmailMarketingService.errorText(
          e,
          'Could not send the email. Please try again.',
        ),
      );
      return null;
    } finally {
      isSending.value = false;
    }
  }
}
