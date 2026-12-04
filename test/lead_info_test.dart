// Lead Details helpers (port of web pages/Leads/leadUtils.js)
import 'package:eazotel/common/utils/turn_away_codes.dart';
import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('form message becomes fields, stay read from it', () {
    final lead = LeadModel.fromJson({
      'Name': 'undefined',
      'Message':
          'check-in: 10/08/2026,check-out: 13/08/2026,number of guest: 5,services: Rooms, Spa',
      'convertedAt': '2026-12-03T12:05:00.000Z',
      'convertedBy': 'sarthak@eazotel.com',
      'meta': {'campaign_name': 'Winter', 'form_id': '42'},
    });
    final fields = LeadInfo.messageFields(lead.message);
    expect(fields.map((f) => f.label), [
      'Check In',
      'Check Out',
      'Number Of Guest',
      'Services',
    ]);
    expect(fields.last.value, 'Rooms, Spa');

    final stay = LeadInfo.stay(lead);
    expect(stay.checkIn, '10/08/2026');
    expect(stay.guests, '5');
    expect(stay.nights, 3);

    expect(LeadInfo.name(lead), 'Unknown');
    expect(lead.convertedBy, 'sarthak@eazotel.com');
    expect(LeadInfo.campaign(lead).map((r) => r.label), [
      'Campaign',
      'Form ID',
    ]);
  });

  test('stay dates from the lead fields, shown as days', () {
    final lead = LeadModel.fromJson({
      'check_in': '2026-12-10',
      'check_out': '2026-12-13T00:00:00.000Z',
      'number_of_guest': 4,
    });
    final s = LeadInfo.stay(lead);
    expect(s.nights, 3);
    expect(s.guests, '4');
    expect(LeadInfo.stayDateText(s.checkIn), 'Thu, 10 Dec 2026');
    expect(LeadInfo.stayDateText('12-10-2026'), 'Mon, 12 Oct 2026');
    expect(LeadInfo.stayDateText('next week'), 'next week');
  });

  test('plain text message is not split', () {
    expect(LeadInfo.messageFields('Hi, I want a room for 2'), isEmpty);
  });

  test('turn away labels and follow-up state', () {
    expect(turnAwayLabel('NR'), 'NR - No Response');
    expect(turnAwayLabel('GD'), 'GD');
    expect(LeadInfo.followUpState(null), '');
    expect(
      LeadInfo.followUpState(DateTime.now().subtract(const Duration(days: 2))),
      'overdue',
    );
    expect(
      LeadInfo.followUpState(DateTime.now().add(const Duration(days: 3))),
      'upcoming',
    );
  });
}
