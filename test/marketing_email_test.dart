import 'package:eazotel/features/setting_screen/profile/controller/profile_setting_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const check = ProfileSettingController.validateMarketingEmail;

  test('good addresses pass', () {
    expect(check('offers@yourhotel.com'), isNull);
    expect(check('a.b+c@mail.co.in'), isNull);
  });

  test('bad addresses show the web message', () {
    for (final bad in [
      '',
      'offers',
      'offers@hotel',
      '@hotel.com',
      'a b@c.com',
    ]) {
      expect(check(bad), 'Enter a valid email address.', reason: bad);
    }
  });
}
