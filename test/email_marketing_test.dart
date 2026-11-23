import 'package:eazotel/features/marketing/models/email_address.dart';
import 'package:eazotel/features/marketing/models/email_html.dart';
import 'package:eazotel/features/marketing/models/email_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('messy addresses are normalized like the web', () {
    expect(
      normalizeEmail(' Hélène.Versavel@Gmail.com '),
      'helene.versavel@gmail.com',
    );
    expect(normalizeEmail('mailto:<SÚMIT@Eazotel.com>'), 'sumit@eazotel.com');
    expect(normalizeEmail('strauß@web.de'), 'strauss@web.de');
    final r = cleanEmails([
      'kåjal@eazotel.com',
      'KAJAL@eazotel.com',
      'kajal@@x',
      'no-at.com',
    ]);
    expect(r.valid, ['kajal@eazotel.com']);
    expect(r.invalid, ['kajal@@x', 'no-at.com']);
    expect(parseEmails('a@x.com, b@y.com; a@x.com'), ['a@x.com', 'b@y.com']);
  });

  test('server errors in plain words', () {
    String t(String e) => describeSendProblem(e).title;
    expect(
      t(
        'INVALID_INPUT: SMTP error from send.one.com: 501 5.1.3 Bad recipient address syntax',
      ),
      'Email address is not valid',
    );
    expect(
      t('550 5.1.1 The email account that you tried to reach does not exist'),
      "This email address doesn't exist",
    );
    expect(
      t('Invalid login: 535 5.7.8 Username and Password not accepted'),
      'Your sending mailbox could not sign in',
    );
    expect(
      t('550 5.7.1 likely unsolicited mail (spam)'),
      "Blocked by the guest's email provider",
    );
    expect(t('421 4.7.0 Try again later'), 'The email server was busy');
    expect(t('weird'), 'The email could not be delivered');
  });

  test('delivered falls back to sent (SMTP never reports delivery)', () {
    expect(EmailStats.fromJson({'sent': 8, 'delivered': 0}).deliveredCount, 8);
    expect(EmailStats.fromJson({'sent': 8, 'delivered': 5}).deliveredCount, 5);
  });

  test('campaign JSON with \$oid / \$date', () {
    final c = EmailCampaign.fromJson({
      '_id': {r'$oid': 'abc'},
      'subject': '',
      'name': 'Test',
      'status': 'Sending',
      'recipientCount': 9,
      'stats': {'sent': 8, 'opened': 1},
      'createdAt': {r'$date': '2026-11-18T06:58:00Z'},
    });
    expect(c.id, 'abc');
    expect(c.title, 'Test');
    expect(c.isLive, true);
    expect(c.createdAt, isNotNull);
  });

  test('typed message becomes simple HTML with preview text', () {
    final html = textToHtml('Hi <b>\n\nBook: https://x.com/a');
    expect(html.contains('&lt;b&gt;'), true);
    expect(html.contains('<a href="https://x.com/a">'), true);
    expect(
      withPreviewText(
        html,
        'Offer inside',
      ).startsWith('<div data-eaz-preheader'),
      true,
    );
  });
}
