// Undo send: countdown text and gian's restore (web undoSend.js)
import 'package:eazotel/features/marketing/models/email_models.dart';
import 'package:eazotel/features/marketing/models/email_undo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('countdown like the web', () {
    expect(undoCountdown(const Duration(minutes: 4, seconds: 40)), '4:40');
    expect(undoCountdown(const Duration(milliseconds: 59100)), '1:00');
    expect(undoCountdown(const Duration(seconds: 5)), '0:05');
    expect(undoCountdown(const Duration(seconds: -3)), '0:00');
  });

  test('restore from the server (old campaign: subject + design)', () {
    final r = EmailRestore.fromServer({
      'subject': 'Diwali offer',
      'fromEmail': 'hello@hotel.com',
      'template': {'name': 'Diwali offer', 'html': '<p>Hi</p>'},
      'toEmails': ['a@b.com', ''],
      'recipientBatchId': 'b1',
      'recipientCount': 12,
      'recipientLabel': 'selected leads',
    });
    expect(r.subject, 'Diwali offer');
    expect(r.template?.html, '<p>Hi</p>');
    expect(r.toEmails, ['a@b.com']);
    expect(r.batchCount, 12);
    expect(EmailRestore.fromServer({}).template, isNull);
  });

  test('scheduled campaign waits with a start time', () {
    final c = EmailCampaign.fromJson({
      '_id': 'c1',
      'status': 'scheduled',
      'scheduledAt': '2026-12-04T10:00:00Z',
    });
    expect(c.isWaiting, isTrue);
    expect(c.hasRunControl, isTrue);
    expect(c.scheduledAt, isNotNull);
    expect(c.withStatus('sending').scheduledAt, isNull);
    expect(
      QueuedEmail(
        campaignId: 'c1',
        startsAt: DateTime(2026),
        count: 1,
        label: 'imported list',
      ).who,
      '1 person (imported list)',
    );
  });
}
