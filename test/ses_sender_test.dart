import 'package:eazotel/features/marketing/models/email_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SesSender reads the gian view (domain waiting + dns provider)', () {
    final s = SesSender.fromJson({
      'kind': 'domain',
      'identity': 'arkayamukteshwar.com',
      'domain': 'arkayamukteshwar.com',
      'fromEmail': 'offers@arkayamukteshwar.com',
      'displayName': 'Arkaya',
      'status': 'pending',
      'signing': false,
      'records': [
        {
          'type': 'CNAME',
          'name': 'abc123._domainkey.arkayamukteshwar.com',
          'value': 'abc123.dkim.amazonses.com',
          'purpose': 'DKIM 1 of 3',
          'required': true,
        },
        {
          'type': 'TXT',
          'name': '_dmarc.arkayamukteshwar.com',
          'value': 'v=DMARC1; p=none;',
          'required': false,
        },
      ],
      'dnsProvider': {
        'id': 'route53',
        'name': 'Amazon Route 53',
        'url': 'https://console.aws.amazon.com/route53/v2/hostedzones',
        'managedByEazotel': true,
        'steps': ['one', 'two'],
      },
    });
    expect(s.isDomain, true);
    expect(s.verified, false);
    expect(s.waiting, true);
    expect(s.from, 'Arkaya <offers@arkayamukteshwar.com>');
    expect(s.records.length, 2);
    expect(s.records.first.hostFor(s.domain), 'abc123._domainkey');
    expect(s.records.last.required, false);
    expect(s.dnsProvider?.managedByEazotel, true);
    expect(s.dnsProvider?.steps.length, 2);
  });

  test('address verified by link shows the optional "via" records', () {
    final s = SesSender.fromJson({
      'kind': 'email',
      'identity': 'reservations@hotel.com',
      'domain': 'hotel.com',
      'fromEmail': 'reservations@hotel.com',
      'status': 'verified',
      'signing': false,
      'records': [
        {'type': 'CNAME', 'name': 'x._domainkey.hotel.com', 'value': 'v'},
      ],
    });
    expect(s.showVia, true);
    expect(s.waiting, true);
    final signed = SesSender.fromJson({
      'kind': 'email',
      'identity': 'reservations@hotel.com',
      'status': 'verified',
      'signing': true,
    });
    expect(signed.showVia, false);
    expect(signed.waiting, false);
  });

  test('hostFor keeps a name that does not end with the domain', () {
    const r = SesRecord(type: 'CNAME', name: 'other.example.org', value: 'v');
    expect(r.hostFor('hotel.com'), 'other.example.org');
  });
}
