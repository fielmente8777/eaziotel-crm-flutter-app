// Lead origin: Meta / Google / Website from the lead, Meta CTWA from the chat
import 'package:eazotel/features/leads/models/lead_origin.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:flutter_test/flutter_test.dart';

LeadModel _lead(Map<String, dynamic> json) => LeadModel.fromJson(json);

void main() {
  test('source page params', () {
    expect(
      LeadOrigin.fromLead(
        _lead({'source_url': 'https://hotel.com/?gclid=abc&utm_campaign=x'}),
      ).kind,
      LeadOriginKind.googleAd,
    );
    expect(
      LeadOrigin.fromLead(
        _lead({'source_url': 'https://hotel.com/?utm_source=instagram'}),
      ).kind,
      LeadOriginKind.metaAd,
    );
    expect(
      LeadOrigin.fromLead(_lead({'source_url': 'https://hotel.com/rooms'})).kind,
      LeadOriginKind.website,
    );
    // gian saves "undefined" when the widget click was not found
    expect(LeadOrigin.fromLead(_lead({'source_url': 'undefined'})).found, false);
    // "digital" must not count as Instagram ("ig")
    expect(
      LeadOrigin.fromLead(
        _lead({'source_url': 'https://hotel.com/?utm_source=digital'}),
      ).kind,
      LeadOriginKind.website,
    );
  });

  test('WhatsApp chat started from a Meta ad', () {
    final origin = LeadOrigin.fromChat([
      {'direction': 'outbound', 'adSourceId': 'x'},
      {
        'direction': 'inbound',
        'adSourceId': '120211',
        'createdAt': '2026-12-05T11:20:00Z',
      },
      {'direction': 'inbound', 'adSourceId': null},
    ]);
    expect(origin.kind, LeadOriginKind.metaAd);
    expect(origin.facts.first.value, '120211');

    expect(
      LeadOrigin.fromChat([
        {'direction': 'inbound', 'adSourceId': null},
      ]).found,
      false,
    );
  });
}
