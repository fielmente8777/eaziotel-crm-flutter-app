// ============================================================
// UNDO SEND  (web: components/Email/undoSend.js, UndoSendBar.jsx)
// A new campaign waits a few minutes ("scheduled") before it goes out.
// Undo deletes it and gives back the email so the compose opens again.
// gian keeps only subject / design / From of it (the web doesn't send its
// compose copy either), so the app keeps its own full copy on the phone
// (To, message, preview text, attachments) for this app run.
// ============================================================

import 'email_html.dart';
import 'email_models.dart';

/// What the compose held, to open it again after Undo
class EmailRestore {
  const EmailRestore({
    this.subject = '',
    this.previewText = '',
    this.fromEmail = '',
    this.toEmails = const [],
    this.bodyText = '',
    this.template,
    this.batchId = '',
    this.batchCount = 0,
    this.batchLabel = '',
    this.attachments = const [],
  });

  final String subject;
  final String previewText;
  final String fromEmail;
  final List<String> toEmails;

  /// the plain message (empty when a template was used)
  final String bodyText;
  final EmailTemplate? template;

  /// people picked as a server batch (leads)
  final String batchId;
  final int batchCount;
  final String batchLabel;
  final List<({String path, String name, int size})> attachments;

  /// gian's `restore` (web compose copy, or subject + design for others)
  factory EmailRestore.fromServer(Map<String, dynamic> m) {
    String s(dynamic v) => v == null ? '' : '$v'.trim();
    final t = m['template'];
    final html = t is Map ? s(t['html']) : '';
    final count = m['recipientCount'];
    return EmailRestore(
      subject: s(m['subject']),
      previewText: s(m['previewText']),
      fromEmail: s(m['fromEmail']),
      toEmails: [
        if (m['toEmails'] is List)
          for (final e in m['toEmails'] as List)
            if (s(e).isNotEmpty) s(e),
      ],
      bodyText: s(m['bodyHtml']).isEmpty ? '' : htmlToText(s(m['bodyHtml'])),
      template: html.isEmpty
          ? null
          : EmailTemplate(
              name: s((t as Map)['name']).isEmpty
                  ? 'Your design'
                  : s(t['name']),
              subject: s(t['subject']),
              html: html,
            ),
      batchId: s(m['recipientBatchId']),
      batchCount: count is num ? count.toInt() : int.tryParse('$count') ?? 0,
      batchLabel: s(m['recipientLabel']),
    );
  }
}

/// A campaign waiting to start (the Undo bar)
class QueuedEmail {
  const QueuedEmail({
    required this.campaignId,
    required this.startsAt,
    required this.count,
    this.label = '',
  });

  final String campaignId;
  final DateTime startsAt;
  final int count;

  /// "selected leads", "imported list"
  final String label;

  String get who =>
      '$count ${count == 1 ? 'person' : 'people'}${label.isEmpty ? '' : ' ($label)'}';
}

/// What Send gave back to the Email marketing page
class SentEmail {
  const SentEmail({
    required this.campaignId,
    this.startsAt,
    required this.count,
    this.label = '',
  });

  final String campaignId;

  /// null = it started at once (no Undo window on this server)
  final DateTime? startsAt;
  final int count;
  final String label;
}

/// "4:59" (web countdown)
String undoCountdown(Duration left) {
  final s = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
