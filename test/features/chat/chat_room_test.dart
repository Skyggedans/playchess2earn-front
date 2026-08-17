import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/chat/data/chat_room_transport.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';

/// The regression shield for the room-descriptor refactor.
///
/// Every destination the chat feature uses is spelled out here, so moving the
/// game rooms while adding the arena one is a test failure rather than a silent
/// change of which topic a player is talking on.
void main() {
  group('destinations', () {
    test("a game's players room", () {
      const room = ChatRoom.game('g-1');

      expect(room.readTopic, '/topic/game/g-1/chat');
      expect(room.sendDestination, '/app/game/g-1/chat');
    });

    test("a game's spectators room", () {
      const room = ChatRoom.spectators('g-1');

      expect(room.readTopic, '/topic/game/g-1/chat/spectators');
      expect(room.sendDestination, '/app/game/g-1/chat/spectators');
    });

    test('the arena room', () {
      const room = ChatRoom.tournament('arena-1');

      expect(room.readTopic, '/topic/tournament/arena-1/chat');
      expect(room.sendDestination, '/app/tournament/arena-1/chat');
    });

    test('the private inbox', () {
      const room = ChatRoom.private(7);

      expect(room.readTopic, '/user/7/chat');
      expect(room.sendDestination, '/user/7/chat');
    });

    test('no destination carries a literal dollar sign', () {
      const rooms = [
        ChatRoom.game('g-1'),
        ChatRoom.spectators('g-1'),
        ChatRoom.tournament('arena-1'),
        ChatRoom.private(7),
      ];

      for (final room in rooms) {
        expect(room.readTopic, isNot(contains(r'$')));
        expect(room.sendDestination, isNot(contains(r'$')));
      }
    });

    test("the two rooms on one board do not collide", () {
      // Same game, different conversations. If these ever coincide, players and
      // spectators land in each other's room.
      expect(
        const ChatRoom.game('g-1').readTopic,
        isNot(const ChatRoom.spectators('g-1').readTopic),
      );
    });
  });

  group('read visibility', () {
    test('public rooms are readable anonymously', () {
      // A guest watching a board or an arena sees the conversation, so these
      // must ride the plain channel.
      expect(const ChatRoom.game('g-1').isPublicRead, isTrue);
      expect(const ChatRoom.spectators('g-1').isPublicRead, isTrue);
      expect(const ChatRoom.tournament('arena-1').isPublicRead, isTrue);
    });

    test('the private inbox is not', () {
      // Subscribing to it over the plain channel would be denied, and a denied
      // SUBSCRIBE closes the whole STOMP connection.
      expect(const ChatRoom.private(7).isPublicRead, isFalse);
    });

    test('only the private inbox lacks a history endpoint', () {
      expect(const ChatRoom.private(7).hasHistory, isFalse);
      expect(const ChatRoom.tournament('arena-1').hasHistory, isTrue);
    });
  });

  group('identity', () {
    test('two rooms built the same way are the same key', () {
      // Riverpod families key on equality; without this every rebuild would
      // open a second subscription to the same topic.
      expect(const ChatRoom.game('g-1'), const ChatRoom.game('g-1'));
      expect(
        const ChatRoom.game('g-1').hashCode,
        const ChatRoom.game('g-1').hashCode,
      );
    });

    test('rooms of different kinds are never equal', () {
      expect(const ChatRoom.game('x'), isNot(const ChatRoom.spectators('x')));
      expect(const ChatRoom.game('x'), isNot(const ChatRoom.tournament('x')));
    });

    test('rooms of the same kind with different ids differ', () {
      expect(
        const ChatRoom.tournament('a'),
        isNot(const ChatRoom.tournament('b')),
      );
    });
  });
}
