// Inbox connect: coexistence import status (web CoexistenceImportCard) and
// the WhatsApp Business app signup URL.
import 'dart:convert';

import 'package:eazotel/features/channel_connect/models/coexistence_import.dart';
import 'package:eazotel/features/channel_connect/services/channel_connect_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('import status like the web card', () {
    final s = CoexistenceImport.fromJson({
      'available': true,
      'open': true,
      'running': true,
      'active': true,
      'deadlineAt': DateTime.now()
          .add(const Duration(hours: 5, minutes: 30))
          .toIso8601String(),
      'contacts': {
        'status': 'in_progress',
        'imported': 1200,
        'waiting': 30,
        'percent': 40,
        'etaSeconds': 90,
      },
      'messages': {'status': 'not_started', 'waitingForContacts': true},
      'can': {'contacts': false, 'messages': false, 'all': false},
    });
    expect(s.visible, isTrue);
    expect(s.contacts.label, '40%');
    expect(
      s.contacts.describe('contacts'),
      '1,200 contacts saved · 30 waiting · about 2 min left',
    );
    expect(s.messages.label, 'Waiting');
    expect(s.timeLeft, startsWith('5 h'));
    expect(CoexistenceImport.fromJson(null).visible, isFalse);

    // both imported -> the card goes away even while the window is open
    final done = CoexistenceImport.fromJson({
      'available': true,
      'open': true,
      'contacts': {'status': 'done', 'imported': 372},
      'messages': {'status': 'done', 'imported': 61},
    });
    expect(done.allDone, isTrue);
    expect(done.visible, isFalse);
  });

  test('business app signup adds featureType to extras', () {
    const url =
        'https://www.facebook.com/v19.0/dialog/oauth?client_id=1&state=abc'
        '&extras=%7B%22feature%22%3A%22whatsapp_embedded_signup%22%7D';
    final out = Uri.parse(ChannelConnectService.withBusinessApp(url));
    final extras = jsonDecode(out.queryParameters['extras']!) as Map;
    expect(extras['feature'], 'whatsapp_embedded_signup');
    expect(extras['featureType'], 'whatsapp_business_app_onboarding');
    expect(out.queryParameters['state'], 'abc');
  });
}
