// Same cases as the web's utils/viewerRules.test.js + the gian-new JSON shapes.
import 'package:eazotel/features/setting_screen/team_management/models/team_activity.dart';
import 'package:eazotel/features/setting_screen/team_management/models/team_member.dart';
import 'package:eazotel/features/setting_screen/team_management/models/team_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Login ID rules (email or name.hotel)', () {
    expect(
      viewerLoginIdProblem('Ashoo.bhatnaggar@spectrahospitality.com'),
      isNull,
    );
    expect(viewerLoginIdProblem('spectra.northwellness'), isNull);
    expect(viewerLoginIdProblem('navneet@'), isNotNull);
    expect(viewerLoginIdProblem('no dots'), isNotNull);
    expect(viewerLoginIdProblem('a.b.c'), isNotNull);
  });

  test('name made from the Login ID like gian-new', () {
    expect(
      viewerNameFor('Ashoo.bhatnaggar@spectrahospitality.com'),
      'Ashoo Bhatnaggar',
    );
    expect(viewerNameFor('spectra.northwellness'), 'Spectra');
  });

  test('pasted rows', () {
    final two = parseViewerRows('Ashoo.b@spectra.com\nnavneet.n@spectra.com');
    expect(two.map((r) => r.loginId), [
      'ashoo.b@spectra.com',
      'navneet.n@spectra.com',
    ]);
    final sheet = parseViewerRows(
      'Name\tLogin ID\nAshoo B\tashoo@spectra.com\tPass1234',
    );
    expect(sheet.single.loginId, 'ashoo@spectra.com');
    expect(sheet.single.name, 'Ashoo B');
    expect(sheet.single.password, 'Pass1234');
    expect(parseViewerRows('a@s.com, b@s.com c@s.com').length, 3);
  });

  test('viewers page + access text', () {
    final page = ViewersPage.fromJson({
      'hotelName': 'North Wellness',
      'properties': [
        {'hid': '1', 'name': 'Lake View'},
        {'hid': '2', 'name': null},
      ],
      'areas': [
        {'id': 'leads', 'label': 'Leads'},
        {'id': 'calls', 'label': 'Calls'},
      ],
      'viewers': [
        {
          'id': 'a1',
          'userId': 'u1',
          'loginId': 'spectra.northwellness',
          'name': 'Spectra',
          'enabled': true,
          'access': {
            'hids': ['1'],
            'areas': null,
          },
          'lastLoginAt': null,
        },
      ],
    });
    final v = page.viewers.single;
    expect(page.whereText(v.access), 'Lake View');
    expect(page.whatText(v.access), 'All areas');
    expect(page.properties[1].name, '2');
    expect(const ViewerAccess(hids: [], areas: null).isComplete, isFalse);
  });

  test('bulk answer by row', () {
    final r = BulkViewersResult.fromJson({
      'rejected': true,
      'problems': [
        {'row': 1, 'field': 'loginId', 'message': 'Already used'},
      ],
      'created': [],
      'failed': [],
    });
    expect(r.rejected, isTrue);
    expect(r.problems[1], 'Already used');
  });

  test('activity item + viewer rows hidden from the team', () {
    final item = TeamActivityItem.fromJson({
      'id': 'x',
      'at': '2026-12-02T10:00:00Z',
      'action': 'viewer.leads_exported',
      'summary': null,
      'actor': {'kind': 'member', 'name': 'Spectra', 'email': null},
      'details': {'viewer': 'spectra.northwellness'},
    });
    expect(item.text, 'Exported leads');
    expect(item.byViewer, isTrue);
    final m = TeamMember.fromJson({
      '_id': {r'$oid': 'abc'},
      'role': 'viewer',
      'emailId': 'spectra.northwellness@view.invalid',
    });
    expect(m.id, 'abc');
    expect(m.isViewer, isTrue);
  });
}
