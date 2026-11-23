import 'package:eazotel/features/global_search/models/global_search_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Shape of the real answer of GET /api/v1/search/41913874?q=test (2026-11-04)
  const real = {
    'query': 'test',
    'totalMatches': 18,
    'modulesMatched': 1,
    'results': [
      {
        'key': 'leads',
        'label': 'Leads',
        'total': 18,
        'items': [
          {
            'id': '6ae859f8a24d9dc5af6755b4',
            'title': 'test',
            'subtitle': '+91 4529272854 · bd@gail.com · eazbot',
            'status': 'Follow Up',
            'date': '2026-11-02T09:38:00.744+00:00',
            'hId': '41913874',
            'phone': '+91 4529272854',
            'convStatus': 'Follow Up',
            'sid': null,
            'source': 'eazbot',
            'link': '/leads/6ae859f8a24d9dc5af6755b4',
          },
        ],
      },
    ],
    'debug': [],
  };

  test('real answer', () {
    final r = SearchResults.fromJson(real);
    expect(r.summary, '18 matches in 1 module');
    final group = r.groups.single;
    expect(group.key, 'leads');
    expect(group.hasMore, isTrue);
    final item = group.items.single;
    expect(item.title, 'test');
    expect(item.hid, '41913874');
    expect(item.sid, '');
    expect(item.date, isNotNull);
  });

  test('call keeps its sid', () {
    final item = SearchItem.fromJson({'id': 'a', 'title': 'x', 'sid': 'abc'});
    expect(item.sid, 'abc');
  });

  test('nothing found and singular text', () {
    final none = SearchResults.fromJson({
      'totalMatches': 0,
      'modulesMatched': 0,
      'results': [],
    });
    expect(none.groups, isEmpty);
    final one = SearchResults.fromJson({
      'totalMatches': 1,
      'modulesMatched': 1,
      'results': [],
    });
    expect(one.summary, '1 match in 1 module');
  });
}
