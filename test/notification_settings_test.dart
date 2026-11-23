import 'package:eazotel/features/setting_screen/notification/models/notification_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a source never saved has both alerts on (like web / gian)', () {
    final s = NotificationSettings.fromJson(null);
    expect(s.sources.length, 5);
    expect(s.source('google').isPhoneAllowed, true);
    expect(s.source('google').isEmailAllowed, true);
    expect(s.callEnabled, false);
    expect(s.calls.keys, ['notAnswered', 'missedCall', 'busy']);
  });

  test('saved values and unknown fields go back unchanged', () {
    final docs = {
      'config': {
        'webform': {
          'email': ['a@b.com'],
          'phone': ['9999999999'],
          'isEmailAllowed': false,
          'isPhoneAllowed': true,
        },
      },
      'callConfig': {
        '_id': 'x1',
        'enabled': true,
        'configs': {
          'busy': {'type': 'template', 'templateName': 't1', 'flowId': ''},
        },
      },
    };
    final s = NotificationSettings.fromJson(docs);
    expect(s.source('webform').isEmailAllowed, false);
    expect(s.countOn(AlertChannel.email), 4);
    final json = s.toJson();
    expect((json['callConfig'] as Map)['_id'], 'x1');
    expect(
      ((json['callConfig'] as Map)['configs'] as Map)['busy']['flowId'],
      '',
    );
    expect(NotificationSettings.fromJson(json).signature, s.signature);
  });

  test('editing the draft changes the signature', () {
    final s = NotificationSettings.fromJson(null);
    final d = s.withSource(
      'eazbot',
      s.source('eazbot').withOn(AlertChannel.phone, false),
    );
    expect(d.signature == s.signature, false);
    expect(s.source('eazbot').isPhoneAllowed, true);
  });
}
