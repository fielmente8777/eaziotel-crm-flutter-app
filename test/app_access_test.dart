import 'package:eazotel/features/dashboard_screen/models/auth_user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final member = AuthUserModel.fromJson({
    'role': 'admin',
    'isAdmin': false,
    'assigned_location': [
      {
        'hid': '111',
        'accessScope': {'cms': 'true', 'whatsapp': true, 'frontDesk': false},
      },
      {'hid': '222'},
    ],
  });

  test('team member sees only what is on for the location', () {
    expect(member.can('cms', '111'), true);
    expect(member.can('whatsapp', '111'), true);
    expect(member.can('frontDesk', '111'), false);
    expect(member.can('enquiriesManagement', '111'), false);
  });

  test('no scope saved for a location = everything (same as web)', () {
    expect(member.can('enquiriesManagement', '222'), true);
  });

  test('admin sees everything', () {
    final admin = AuthUserModel.fromJson({'isAdmin': true});
    expect(admin.can('anything', '111'), true);
  });
}
