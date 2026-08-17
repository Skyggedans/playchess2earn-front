import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/chat/data/mappers/chat_mapper.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';

/// The wire format, with the arena room's type in it.
///
/// Before `TOURNAMENT` existed on this side, one arena message threw inside
/// `ChatMessageModel.fromJson` and took the whole decode with it — so the
/// symptom was not "one message missing", it was an empty room.
Map<String, dynamic> message(String type) => {
  'id': 'm-1',
  't': type,
  'ca': '2026-08-17T12:00:00Z',
  'c': 'hello',
};

void main() {
  group('message type', () {
    test('an arena message decodes', () {
      final model = ChatMessageModel.fromJson(message('TOURNAMENT'));

      expect(model.type, ChatMessageModelType.TOURNAMENT);
      expect(
        chatMessageModelToChatMessage(model).type,
        ChatMessageType.tournament,
      );
    });

    test('every wire type maps to a domain type', () {
      const expected = {
        'PRIVATE': ChatMessageType.private,
        'IN_GAME': ChatMessageType.inGame,
        'SPECTATOR': ChatMessageType.spectator,
        'SYSTEM': ChatMessageType.system,
        'TOURNAMENT': ChatMessageType.tournament,
      };

      for (final entry in expected.entries) {
        final model = ChatMessageModel.fromJson(message(entry.key));

        expect(
          chatMessageModelToChatMessage(model).type,
          entry.value,
          reason: 'wire type ${entry.key}',
        );
      }
    });

    test('the two enums stay the same size', () {
      // A value added on one side only is exactly how TOURNAMENT went missing.
      expect(ChatMessageModelType.values.length, ChatMessageType.values.length);
    });
  });

  group('payload', () {
    test('the compact keys survive the mapping', () {
      final model = ChatMessageModel.fromJson({
        ...message('TOURNAMENT'),
        'q': {'who': 'someone', 'text': 'quoted'},
        'sc': 'waitingForOpponent',
        'sp': {'nickname': 'winged004'},
      });

      final entity = chatMessageModelToChatMessage(model);

      expect(entity.id, 'm-1');
      expect(entity.content, 'hello');
      expect(entity.quote?.who, 'someone');
      expect(entity.quote?.text, 'quoted');
      expect(entity.systemCode, 'waitingForOpponent');
      expect(entity.params['nickname'], 'winged004');
    });
  });
}
