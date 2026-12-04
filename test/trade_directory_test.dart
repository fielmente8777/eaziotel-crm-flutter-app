// Trade Directory models (gian-new partner-view / facets shapes, web tradeUtils)
import 'package:eazotel/features/trade_directory/models/trade_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('masked directory partner', () {
    final p = TradePartner.fromJson({
      'id': 'p1',
      'company': 'Sarva Tours',
      'person': 'Ravi',
      'designation': 'Owner',
      'segment': 'travel_agent',
      'city': 'Delhi',
      'state': 'Delhi',
      'phones': ['+91 98••• •••45'],
      'morePhones': 2,
      'emails': ['r•••••@gmail.com'],
      'reach': {'whatsapp': true, 'email': true, 'phone': true},
      'optOut': {'email': true, 'whatsapp': false},
      'masked': true,
    });
    expect(p.title, 'Sarva Tours');
    expect(p.subtitle, 'Ravi · Owner');
    expect(p.location, 'Delhi, Delhi');
    expect(p.morePhones, 2);
    expect(p.canWhatsapp, isTrue);
    expect(p.canEmail, isFalse);
    expect(TradePartner.fromJson({'id': 'x'}).title, 'Unlisted agency');
  });

  test('facets: states and cities merged by name', () {
    final f = TradeFacets.fromJson({
      'total': 10,
      'segments': [
        {'segment': 'mice', 'count': 4},
      ],
      'states': [
        {'state': 'Gujarat', 'count': 3},
        {'state': 'gujarat', 'count': 2},
        {'state': 'Delhi', 'count': 6},
      ],
      'cities': [
        {'city': 'Ahmedabad', 'state': 'Gujarat', 'count': 2},
        {'city': 'Ahmedabad', 'state': '', 'count': 1},
        {'city': 'Surat', 'state': 'Gujarat', 'count': 1},
      ],
      'reach': {'whatsapp': 7, 'email': 5, 'phone': 9},
    });
    expect(f.segments['mice'], 4);
    expect(f.states.first, ('Delhi', 6));
    expect(f.states[1], ('Gujarat', 5));
    expect(f.citiesOf(''), [('Ahmedabad', 3), ('Surat', 1)]);
    expect(f.citiesOf('Gujarat'), [('Ahmedabad', 2), ('Surat', 1)]);
  });

  test('audience: picked ids or the filter', () {
    expect(const TradeAudience(pool: 'mine', ids: ['a']).toJson(), {
      'pool': 'mine',
      'ids': ['a'],
    });
    final json = const TradeAudience(
      pool: 'directory',
      filter: TradeFilter(segment: 'mice', city: 'Pune'),
    ).toJson();
    expect(json['segments'], ['mice']);
    expect(json['city'], 'Pune');
    expect(json.containsKey('ids'), isFalse);
  });
}
