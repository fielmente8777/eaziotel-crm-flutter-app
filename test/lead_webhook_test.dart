import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/features/setting_screen/profile/models/lead_webhook.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ndid = '5617a084-5783-4bac-b299-bdb6e8e471bb';

  String value(LeadWebhook w, String label) =>
      w.fields.firstWhere((f) => f.label == label).value;

  test('values are built like the web page', () {
    final w = LeadWebhook.build(
      ndid: ndid,
      hid: '11974255',
      domain: 'testmulti',
    );

    expect(w.map((e) => e.title), [
      'Eazotel website form',
      'Google Ads lead forms',
      'WordPress (Elementor forms)',
      'Webflow forms',
    ]);
    expect(
      value(w[0], 'Endpoint (POST)'),
      '${BaseUrl.production}/eazotel/addcontacts',
    );
    expect(value(w[0], 'Form domain (Domain)'), 'testmulti');
    expect(value(w[0], 'Location id (hId)'), '11974255');
    expect(
      value(w[1], 'Webhook URL'),
      '${BaseUrl.production2}/api/v1/lead-webhook/create',
    );
    expect(value(w[1], 'Key'), ndid);
    expect(
      value(w[2], 'Webhook URL'),
      '${BaseUrl.production2}/api/v1/lead-webhook/wordpress/$ndid/create',
    );
    expect(
      value(w[3], 'Webhook URL'),
      '${BaseUrl.production2}/api/v1/lead-webhook/webflow/$ndid/create?hid=11974255',
    );
  });

  test('no hid or domain: those rows go, Webflow has no query', () {
    final w = LeadWebhook.build(ndid: ndid, hid: '', domain: '');

    expect(w[0].fields.map((f) => f.label), ['Endpoint (POST)']);
    expect(value(w[3], 'Webhook URL'), endsWith('/create'));
  });
}
