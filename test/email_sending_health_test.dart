import 'package:eazotel/features/marketing/models/email_models.dart';
import 'package:eazotel/features/marketing/models/email_quota_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('quota JSON (gian /email-marketing/quota) is read', () {
    final q = EmailQuota.fromJson({
      'checkedAt': '2026-11-19T08:00:00.000Z',
      'sender': {
        'email': 'reservas@villaantilla.com',
        'host': 'send.one.com',
        'connected': true,
        'status': 'connected',
        'provider': 'One.com',
      },
      'status': {
        'level': 'slowed',
        'title': 'Slowed down',
        'detail': 'x',
        'until': '2026-11-19T08:05:15.000Z',
      },
      'usage': {'fiveMinutes': 24, 'hour': 24, 'day': 1316, 'pending': 5604},
      'live': [
        {
          'id': 'c1',
          'subject': 'Black Friday',
          'status': 'sending',
          'state': 'waiting',
          'total': 7249,
          'sent': 1790,
          'failed': 2,
          'pending': 5457,
          'perFiveMinutes': 24,
          'perHour': 24,
          'lastSentAt': '2026-11-19T07:58:00.000Z',
          'recent': [
            {
              'at': '2026-11-19T07:58:00.000Z',
              'to': 'a@b.com',
              'ok': true,
              'kind': 'accepted',
              'code': 250,
              'response': 'Accepted',
            },
          ],
          'next': [
            {'email': 'n1@x.com', 'name': null},
          ],
        },
      ],
      'lastReply': {
        'at': '2026-11-19T07:59:00.000Z',
        'to': 'x@y.com',
        'ok': false,
        'kind': 'rate_limited',
        'code': 421,
        'response': '421 4.7.0 Try again later',
        'meaning': 'slow',
      },
      'replies': [
        {
          'at': '2026-11-19T07:59:00.000Z',
          'to': 'x@y.com',
          'ok': false,
          'kind': 'rate_limited',
          'code': 421,
          'response': '421',
        },
      ],
      'repliesSource': 'recipient',
      'repliesNextBefore': '2026-11-19T07:00:00.000Z',
      'replyCounts': {'accepted': 1316, 'rate_limited': 3, 'blocked': 0},
      'pausedCampaigns': [],
      'note': 'n',
    });
    expect(q.sender.provider, 'One.com');
    expect(q.status.level, 'slowed');
    expect(q.status.until, isNotNull);
    expect(q.pending, 5604);
    expect(q.live.single.share, closeTo(1792 / 7249, 1e-9));
    expect(q.live.single.next, ['n1@x.com']);
    expect(q.lastReply!.code, 421);
    expect(q.repliesSource, 'recipient');
    expect(q.repliesNextBefore, isNotNull);
    expect(q.replyCounts, {'accepted': 1316, 'rate_limited': 3});
  });

  test('replies page and empty cursor', () {
    final page = QuotaRepliesPage.fromJson({
      'items': [],
      'hasMore': false,
      'nextBefore': null,
    });
    expect(page.items, isEmpty);
    expect(page.nextBefore, isNull);
  });

  test('stop / start rules on a campaign', () {
    EmailCampaign c(String status, DateTime? updated) =>
        EmailCampaign.fromJson({
          '_id': 'c1',
          'status': status,
          'stats': {},
          if (updated != null) 'updatedAt': updated.toUtc().toIso8601String(),
        });
    expect(c('sending', DateTime.now()).hasRunControl, isTrue);
    expect(c('sent', DateTime.now()).hasRunControl, isFalse);
    expect(c('stopping', DateTime.now()).isLive, isTrue);
    expect(c('stopping', DateTime.now()).stuckStopping, isFalse);
    expect(
      c(
        'stopping',
        DateTime.now().subtract(const Duration(minutes: 5)),
      ).stuckStopping,
      isTrue,
    );
    expect(c('sending', DateTime.now()).withStatus('paused').status, 'paused');
  });
}
