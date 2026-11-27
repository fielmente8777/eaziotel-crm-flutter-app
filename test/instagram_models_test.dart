import 'package:eazotel/features/instagram/models/instagram_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Instagram conversation + message parse like gian sends them', () {
    final recent = DateTime.now()
        .subtract(const Duration(hours: 2))
        .toUtc()
        .toIso8601String();
    final c = IgConversation.fromJson({
      '_id': 'c1',
      'igsid': '123456789',
      'username': 'rahul.s',
      'last_message': {'text': 'Hi', 'sender': 'user', 'created_at': recent},
      'last_user_message_at': recent,
      'unread_count': 2,
      'handling': {'mode': 'HUMAN', 'by': 'a@b.com'},
    });
    expect(c.displayName, '@rahul.s');
    expect(c.canReply, isTrue);
    expect(c.unread, 2);
    expect(c.handling.isAi, isFalse);

    final old = IgConversation.fromJson({'_id': 'c2', 'igsid': '987654321'});
    expect(old.displayName, 'Instagram user 4321');
    expect(old.canReply, isFalse);
    expect(old.handling.isAi, isTrue);

    final m = IgMessage.fromJson({
      '_id': 'm1',
      'mid': 'mid.1',
      'conversationId': 'c1',
      'sender': 'me',
      'messageType': 'like_heart',
      'attachments': [
        {'type': 'like_heart'},
      ],
      'status': 'read',
      'reaction': {'emoji': '😍'},
      'timestamp': recent,
    });
    expect(m.fromMe, isTrue);
    expect(m.isHeart, isTrue);
    expect(m.reaction, '😍');
    expect(m.same(IgMessage.fromJson({'mid': 'mid.1'})), isTrue);
  });
}
