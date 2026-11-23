import 'package:eazotel/features/ai_assistant/models/ai_training_models.dart';
import 'package:eazotel/features/ai_assistant/models/knowledge_base_models.dart';
import 'package:eazotel/features/ai_assistant/services/ai_rule_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Kb helpers', () {
    test('label / slug / singular like the web', () {
      expect(Kb.label('source_domain'), 'Source Domain');
      expect(Kb.label('kb_meta'), 'KB Meta');
      expect(Kb.slug('  Spa Services! '), 'spa_services');
      expect(Kb.singular('Rooms'), 'Room');
      expect(Kb.singular('Galleries'), 'Gallery');
      expect(Kb.singular('Address'), 'Address');
    });

    test('set / delete by path, in place', () {
      final kb = Kb.copy(Kb.empty());
      Kb.setAt(kb, ['knowledge_base', 'business', 'brand'], 'Sea View');
      expect(
        Kb.valueAt(kb, ['knowledge_base', 'business', 'brand']),
        'Sea View',
      );

      final faqs = Kb.valueAt(kb, ['knowledge_base', 'faqs']) as List;
      faqs.addAll(['a', 'b', 'c']);
      Kb.setAt(kb, ['knowledge_base', 'faqs', 1], 'B');
      Kb.deleteAt(kb, ['knowledge_base', 'faqs', 0]);
      expect(Kb.valueAt(kb, ['knowledge_base', 'faqs']), ['B', 'c']);

      Kb.deleteAt(kb, ['knowledge_base', 'dining']);
      expect((kb['knowledge_base'] as Map).containsKey('dining'), isFalse);

      // a missing parent becomes an object
      Kb.setAt(kb, ['knowledge_base', 'spa', 'hours'], '9-5');
      expect(Kb.valueAt(kb, ['knowledge_base', 'spa', 'hours']), '9-5');
    });

    test('blank copy of an item keeps the fields, empties the values', () {
      expect(
        Kb.blankLike({
          'name': 'Deluxe',
          'size': 30,
          'ac': true,
          'tags': ['x'],
          'bed': {'type': 'King'},
        }),
        {
          'name': '',
          'size': 0,
          'ac': false,
          'tags': <dynamic>[],
          'bed': {'type': ''},
        },
      );
    });

    test('generated KB: plain, wrapped, in a list, invalid', () {
      expect(Kb.unwrapGenerated({'a': 1}), {'a': 1});
      expect(
        Kb.unwrapGenerated({
          'success': true,
          'knowledgeBase': {'a': 2},
        }),
        {'a': 2},
      );
      expect(
        Kb.unwrapGenerated([
          {'a': 3},
        ]),
        {'a': 3},
      );
      expect(Kb.unwrapGenerated('oops'), isNull);
    });

    test('media links', () {
      expect(Kb.isMediaUrl('https://x.com/a/room.JPG?v=1'), isTrue);
      expect(Kb.isMediaUrl('https://x.com/brochure.pdf'), isTrue);
      expect(Kb.isMediaUrl('https://x.com/page'), isFalse);
      expect(Kb.isMediaUrl('room.jpg'), isFalse);
      expect(Kb.isImageUrl('https://x.com/a.png'), isTrue);
    });

    test('list item name falls back like the web', () {
      final item = KbListItem.fromJson({
        '_id': '1',
        'knowledge_base': {
          'business': {'brand': 'Sea View'},
        },
        'source_url': 'https://seaview.com',
      });
      expect(item.name, 'Sea View');
      expect(item.domain, 'https://seaview.com');
      expect(KbListItem.fromJson({'_id': '2'}).name, 'Untitled');
    });
  });

  group('AI rule files', () {
    test('CSV import: defaults, yes/no, BOM', () {
      final rows = AiRuleFiles.read(
        'rules.csv',
        '﻿ruleText,category,enabled\n'
            '"Be warm, short",tone,yes\n'
            'No discounts above 10%,,off\n',
      );
      expect(rows.length, 2);
      expect(rows[0].ruleText, 'Be warm, short');
      expect(rows[0].category, 'tone');
      expect(rows[0].enabled, isTrue);
      expect(rows[1].category, 'other');
      expect(rows[1].enabled, isFalse);
    });

    test('JSON import + errors', () {
      final rows = AiRuleFiles.read(
        'rules.json',
        '[{"ruleText":"Hi","category":"policy","enabled":false}]',
      );
      expect(rows.single.enabled, isFalse);

      expect(
        () => AiRuleFiles.read('r.txt', 'x'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => AiRuleFiles.read('r.json', '[{"ruleText":"x","category":"bad"}]'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => AiRuleFiles.read('r.csv', 'ruleText,category\n,tone\n'),
        throwsA(isA<FormatException>()),
      );
    });

    test('export round trip', () {
      final rules = [
        const AiRule(
          id: '1',
          ruleText: 'Say "namaste", always',
          category: 'tone',
          enabled: true,
        ),
        const AiRule(id: '2', ruleText: 'x', category: 'other', enabled: false),
      ];
      final back = AiRuleFiles.read('a.csv', AiRuleFiles.toCsv(rules));
      expect(back[0].ruleText, 'Say "namaste", always');
      expect(back[1].enabled, isFalse);

      final fromJson = AiRuleFiles.read('a.json', AiRuleFiles.toJson(rules));
      expect(fromJson.length, 2);
    });
  });

  test('rule category: unknown -> Other', () {
    expect(AiRuleCategory.of('nope').value, 'other');
    expect(
      AiRule.fromJson({
        '_id': 'a',
        'ruleText': ' x ',
        'enabled': true,
      }).category,
      'other',
    );
  });
}
