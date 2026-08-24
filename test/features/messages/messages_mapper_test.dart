import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/messages/data/mappers/messages_mapper.dart';
import 'package:playchess2earn/src/features/messages/data/models/messages.dart';

void main() {
  test('an inbox row carries who, what and how much is unread', () {
    final model = ConversationSummaryModel.fromJson(const {
      'id': 3,
      'otherUser': {'id': 9, 'n': 'winged004'},
      'lastMessageAt': 1755734400000,
      'lastMessagePreview': 'see you at the board',
      'unreadCount': 2,
    });

    final entity = conversationSummaryModelToEntity(model);

    expect(entity.id, 3);
    expect(entity.otherUser?.nickname, 'winged004');
    expect(entity.lastMessageAt?.millisecondsSinceEpoch, 1755734400000);
    expect(entity.lastMessagePreview, 'see you at the board');
    expect(entity.unreadCount, 2);
  });

  // Opening a thread from a profile creates it before a word is typed, so this
  // is a real state — and the epoch would sort a brand-new thread to the bottom
  // of the inbox as though it were ancient.
  test('a thread nobody has written in has no last message, not the epoch', () {
    final model = ConversationSummaryModel.fromJson(const {
      'id': 4,
      'otherUser': {'id': 9, 'n': 'winged004'},
      'unreadCount': 0,
    });

    final entity = conversationSummaryModelToEntity(model);

    expect(entity.lastMessageAt, isNull);
    expect(entity.lastMessagePreview, isNull);
  });

  test('an opened conversation carries the room key the transport needs', () {
    final model = ConversationModel.fromJson(const {
      'id': 3,
      'otherUser': {'id': 9, 'n': 'winged004'},
      'roomKey': 'dm:7:9',
    });

    final entity = conversationModelToEntity(model);

    expect(entity.id, 3);
    expect(entity.roomKey, 'dm:7:9');
    expect(entity.otherUser?.nickname, 'winged004');
  });

  test(
    'a deleted account leaves a thread without a counterpart, not a crash',
    () {
      final model = ConversationSummaryModel.fromJson(const {
        'id': 5,
        'unreadCount': 0,
      });

      expect(conversationSummaryModelToEntity(model).otherUser, isNull);
    },
  );
}
