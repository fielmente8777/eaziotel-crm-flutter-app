import 'package:eazotel/core/update/app_update_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isNewer compares numbers, not text', () {
    expect(AppUpdateChecker.isNewer('1.1.3', '1.1.2'), true);
    expect(AppUpdateChecker.isNewer('1.1.10', '1.1.9'), true);
    expect(AppUpdateChecker.isNewer('1.2', '1.1.9'), true);
    expect(AppUpdateChecker.isNewer('1.1.2', '1.1.2'), false);
    expect(AppUpdateChecker.isNewer('1.1.2+14', '1.1.2'), false);
    expect(AppUpdateChecker.isNewer('1.1.1', '1.1.2'), false);
    expect(AppUpdateChecker.isNewer('v1.1.3', '1.1.2'), true);
  });
}
