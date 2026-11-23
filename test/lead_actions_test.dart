import 'package:eazotel/features/leads/models/lead_csv.dart';
import 'package:eazotel/features/leads/models/lead_form_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parse', () {
    test('quotes, commas, new lines, empty lines, byte order mark', () {
      final rows = LeadCsv.parse(
        '﻿Name,Phone,Notes\r\n'
        '"Sharma, Priya",+91 98765,"said ""hi""\nthen left"\r\n'
        '\r\n'
        'Ravi,123\r\n',
      );
      expect(rows.length, 2);
      expect(rows[0]['Name'], 'Sharma, Priya');
      expect(rows[0]['Notes'], 'said "hi"\nthen left');
      expect(rows[1]['Notes'], '');
    });

    test('semicolon files, last line without new line', () {
      final rows = LeadCsv.parse('Name;Email\nRavi;r@x.com');
      expect(rows.single, {'Name': 'Ravi', 'Email': 'r@x.com'});
    });

    test('only a header = no leads', () {
      expect(LeadCsv.parse('Name,Phone\n'), isEmpty);
      expect(LeadCsv.parse(''), isEmpty);
    });
  });

  group('rowToLead', () {
    test('finds columns by loose name, keeps the whole row', () {
      final row = {
        'Full Name': 'Priya',
        'Mobile Number': '98765',
        'Lead Source': 'Facebook',
        'Date': '2023-02-27 - 19:16',
        'City': 'Goa',
      };
      final lead = LeadCsv.rowToLead(row);
      expect(lead['Name'], 'Priya');
      expect(lead['Contact'], '98765');
      expect(lead['created_from'], 'facebook');
      expect(lead['Created_at'], '2023-02-27T19:16:00.000Z');
      expect(lead['other_details'], row);
    });

    test('other date formats are left for the server', () {
      final lead = LeadCsv.rowToLead({'Date': '27/02/2023'});
      expect(lead['Created_at'], isNull);
    });
  });

  group('encode', () {
    test('hides internal fields, every column, nested as JSON', () {
      final text = LeadCsv.encode([
        {
          '_id': 'x',
          'ndid': 'n',
          'Name': 'A, B',
          'chats': [1],
        },
        {'Name': 'C', 'status': 'Open'},
      ]);
      expect(text.startsWith('﻿'), isTrue);
      final lines = text.substring(1).split('\r\n');
      expect(lines[0], 'Name,chats,status');
      expect(lines[1], '"A, B",[1],');
      expect(lines[2], 'C,,Open');
    });

    test('what we write can be read back', () {
      final text = LeadCsv.encode([
        {'Name': 'say "hi"\nok', 'Email': 'a@b.c'},
      ]);
      final row = LeadCsv.parse(text).single;
      expect(row['Name'], 'say "hi"\nok');
      expect(row['Email'], 'a@b.c');
    });
  });

  test('phone and email checks are the same as web', () {
    expect(isLeadPhone('+91 98765 43210'), isTrue);
    expect(isLeadPhone('(011) 234-5678'), isTrue);
    expect(isLeadPhone('12345'), isFalse);
    expect(isLeadPhone('abc1234567'), isFalse);
    expect(isLeadEmail('a@b.co'), isTrue);
    expect(isLeadEmail('a@b'), isFalse);
  });
}
