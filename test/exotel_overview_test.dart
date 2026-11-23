import 'package:eazotel/features/setting_screen/integration/models/exotel_overview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Real answer of GET /api/v1/call/account/overview (2026-11-04), keys changed
  const real = {
    'connected': true,
    'connectedAt': '2026-04-07T12:37:12.769Z',
    'updatedAt': '2026-04-07T12:37:12.769Z',
    'config': {
      'accountSID': 'sid',
      'subDomain': 'api.exotel.com',
      'virtualNumber': '04448133636',
      'apiKey': 'ab****',
    },
    'balance': {
      'amount': 3381.43,
      'currency': 'INR',
      'pricingPlan': null,
      'updatedAt': null,
      'isLow': false,
      'isEmpty': false,
      'lowThreshold': 500,
      'level': 'ok',
      'daysLeft': 3555.4,
      'runsOutAt': '2036-07-29T16:39:47.623Z',
      'dailySpend': 0.95,
    },
    'balanceError': null,
    'checkedAt': '2026-11-04T06:18:18.563Z',
  };

  test('real answer: healthy, three good checks', () {
    final o = ExotelOverview.fromJson(real);
    expect(o.connected, isTrue);
    expect(o.virtualNumber, '04448133636');
    expect(o.balance!.tone, ExotelLevel.ok);
    expect(o.balance!.toneLabel, 'Healthy');
    expect(o.balance!.filled, 1);
    expect(o.balance!.note, contains('About 3555 days of calls left'));
    expect(o.balance!.note, contains('a day)'));
    expect(o.checks.map((c) => c.level), everyElement(ExotelLevel.ok));
    expect(o.checks.map((c) => c.id), ['keys', 'balance', 'number']);
  });

  test('forecast level wins over isLow', () {
    final b = ExotelBalance.fromJson({
      'amount': 900,
      'lowThreshold': 500,
      'isLow': false,
      'level': 'low',
    });
    expect(b.tone, ExotelLevel.warn);
  });

  test('old server without level: isLow / isEmpty, threshold note', () {
    final low = ExotelBalance.fromJson({
      'amount': 100,
      'lowThreshold': 500,
      'isLow': true,
    });
    expect(low.tone, ExotelLevel.warn);
    expect(low.note, contains('We warn you below'));
    final empty = ExotelBalance.fromJson({'amount': 0, 'isEmpty': true});
    expect(empty.tone, ExotelLevel.error);
  });

  test('rejected keys: no balance, keys check is an error', () {
    final o = ExotelOverview.fromJson({
      'connected': true,
      'config': {'accountSID': 'sid'},
      'balance': null,
      'balanceError': {'status': 401, 'message': 'Authentication failed'},
    });
    expect(o.balance, isNull);
    final keys = o.checks.firstWhere((c) => c.id == 'keys');
    expect(keys.level, ExotelLevel.error);
    expect(
      o.checks.firstWhere((c) => c.id == 'number').level,
      ExotelLevel.error,
    );
  });

  test('not connected: no checks', () {
    expect(ExotelOverview.fromJson({'connected': false}).checks, isEmpty);
  });
}
