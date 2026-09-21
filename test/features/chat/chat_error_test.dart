// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

/// A refusal must not cost you the conversation.
///
/// The room's channel multiplexes messages and the server's rejections, and the
/// timeline renders an errored controller as "no messages yet" — so an
/// unhandled "you're posting too fast" would blank the chat it was posted into.
void main() {
  group('error codes', () {
    test('the chat codes resolve', () {
      expect(
        StompErrorCode.fromCode('CHAT_RATE_LIMITED'),
        StompErrorCode.chatRateLimited,
      );
      expect(StompErrorCode.fromCode('CHAT_MUTED'), StompErrorCode.chatMuted);
      expect(
        StompErrorCode.fromCode('CHAT_MESSAGE_TOO_LONG'),
        StompErrorCode.chatMessageTooLong,
      );
    });

    test('an unknown code is shrugged at rather than thrown on', () {
      // fromCode runs inside a STOMP frame callback: throwing there would make
      // an older client fail deep in its transport the day the server learns a
      // new code.
      expect(
        StompErrorCode.fromCode('SOMETHING_INVENTED_LATER'),
        StompErrorCode.unknown,
      );
    });

    test('the existing game codes still resolve', () {
      expect(
        StompErrorCode.fromCode('MOVE_NOT_VALID'),
        StompErrorCode.moveNotValid,
      );
    });

    test('GR-INTER-01: a command refused as stale has a name', () {
      // The game row is optimistically locked on the server: a move computed
      // from a board another write replaced comes back as this, with the
      // current frame republished alongside.
      expect(
        StompErrorCode.fromCode('GAME_STATE_STALE'),
        StompErrorCode.gameStateStale,
      );
    });
  });

  group('the message stream survives a refusal', () {
    /// The datasource's shape: map the room's frames, swallow refusals.
    Stream<IList<ChatMessageModel>> messages(Stream<dynamic> source) => source
        .where((data) => data is List)
        .map(
          (data) => List<Map<String, dynamic>>.from(
            data as List,
          ).map(ChatMessageModel.fromJson).toList().lock,
        )
        .handleError((Object _) {}, test: (error) => error is StompException);

    test('a refusal does not end the stream or lose later messages', () async {
      final source = StreamController<dynamic>();

      final received = <int>[];

      final done = messages(
        source.stream,
      ).listen((batch) => received.add(batch.length)).asFuture<void>();

      source.add([
        {'id': 'a', 't': 'TOURNAMENT', 'ca': '2026-08-17T12:00:00Z', 'c': 'hi'},
      ]);
      source.addError(
        StompException(StompErrorCode.chatRateLimited, 'slow down'),
      );
      source.add([
        {'id': 'b', 't': 'TOURNAMENT', 'ca': '2026-08-17T12:00:01Z', 'c': 'ok'},
      ]);

      await source.close();
      await done;

      // Both batches arrived: the refusal in between was absorbed.
      expect(received, [1, 1]);
    });
  });
}
