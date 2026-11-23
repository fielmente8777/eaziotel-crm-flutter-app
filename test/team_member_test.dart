import 'package:eazotel/features/setting_screen/team_management/models/team_member.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = {
    'displayName': 'Sumant Kumar',
    'emailId': 'sumant@x.com',
    'phone': '917497042180',
    'role': 'admin',
    'isAdmin': false,
    'createdAt': '2026-03-19 08:28:21.634434',
    'assigned_location': [
      {
        'hid': '41913874',
        'disPlayLocation': 'Charkhi Dadri',
        'accessScope': {'cms': 'true', 'grm': true, 'seoManager': false},
      },
    ],
  };

  test('string "true" counts as granted and unknown keys are kept', () {
    final m = TeamMember.fromJson(json);
    expect(m.initials, 'SK');
    expect(m.isOwner, false);
    expect(m.worksAt('41913874'), true);
    expect(m.accessCount('41913874'), 2);
    expect(m.accessCount('999'), 0);
    final out = m.locations.first.toJson();
    expect(out['disPlayLocation'], 'Charkhi Dadri');
    expect((out['accessScope'] as Map)['grm'], true);
  });

  test('superadmin is the owner; search matches phone', () {
    final m = TeamMember.fromJson({...json, 'role': 'superadmin'});
    expect(m.isOwner, true);
    expect(m.matches('7497'), true);
    expect(m.matches('nobody'), false);
  });

  test('new location starts with every permission off', () {
    final l = TeamLocation(hid: '1');
    expect(l.grantedCount, 0);
    expect(l.withAccess('cms', 'true').grantedCount, 1);
  });
}
