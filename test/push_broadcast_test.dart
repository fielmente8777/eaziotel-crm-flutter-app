import 'package:eazotel/features/push_broadcast/models/push_broadcast_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('audience: users with name / hotel, search matches all three', () {
    final a = PushAudienceData.fromJson({
      'devices': 3,
      'users': [
        {
          'email': 'Hem@Eazotel.com',
          'name': 'Hem',
          'ndid': 'n1',
          'hotelName': 'Arkaya',
          'devices': 2,
          'platforms': ['android'],
          'appVersion': '1.1.2',
          'lastSeenAt': '2026-11-24T07:00:00Z',
        },
        {'email': '', 'devices': 1},
      ],
    });
    expect(a.devices, 3);
    expect(a.users.length, 1);
    final u = a.users.first;
    expect(u.email, 'hem@eazotel.com');
    expect(u.label, 'Hem');
    expect(u.matches('arka'), true);
    expect(u.matches('HEM@'), true);
    expect(u.matches('zzz'), false);
    expect(u.lastSeenAt, isNotNull);
  });

  test('broadcast from history', () {
    final b = PushBroadcast.fromJson({
      '_id': {r'$oid': 'abc'},
      'title': 'New update',
      'body': 'Tap',
      'audience': 'users',
      'emails': ['a@b.com'],
      'devices': 2,
      'sent': 1,
      'failed': 1,
      'url': 'https://play.google.com/x',
      'createdAt': {r'$date': '2026-11-24T07:00:00Z'},
    });
    expect(b.id, 'abc');
    expect(b.toEveryone, false);
    expect(b.sent, 1);
    expect(b.createdAt, isNotNull);
    expect(PushBroadcast.fromJson({'_id': 'x', 'title': 't'}).toEveryone, true);
  });
}
