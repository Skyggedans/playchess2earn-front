import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/realtime_game_state_adapter.dart';
import 'package:playchess2earn/src/features/players/data/mappers/players_mapper.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';
import 'package:playchess2earn/src/features/watch/data/mappers/watch_mapper.dart';
import 'package:playchess2earn/src/features/watch/data/models/watch_highlights.dart';

/// Which account is the computer travels on every shape a player is drawn
/// from (EG-883): `isBot` on the REST user and the leaderboard row, `bt` on
/// the realtime user, and `whiteIsBot` / `blackIsBot` on a live board. An
/// older server sends none of them, and everything still decodes as human.
void main() {
  group('the REST user', () {
    test('a payload without the flag decodes as a human', () {
      final user = decodeRestUser(
        UserModel.fromJson(const {'id': 1, 'nickname': 'winged004'}),
      );

      expect(user.isBot, isFalse);
    });

    test('isBot marks the computer', () {
      final user = decodeRestUser(
        UserModel.fromJson(const {
          'id': 9,
          'nickname': 'Computer · Easy',
          'isBot': true,
        }),
      );

      expect(user.isBot, isTrue);
    });
  });

  group('the realtime user', () {
    test('a frame without bt decodes as a human', () {
      final user = decodeRealtimeUser(
        StompUserModel.fromJson(const {'id': 1, 'n': 'winged004'}),
      );

      expect(user.isBot, isFalse);
    });

    test('bt marks the computer', () {
      final user = decodeRealtimeUser(
        StompUserModel.fromJson(const {'id': 9, 'n': 'bot', 'bt': true}),
      );

      expect(user.isBot, isTrue);
    });
  });

  group('a live board', () {
    test('a frame without the flags has two humans', () {
      final state = decodeRealtimeGameState(const {'id': 'g1'});

      expect(state.whiteIsBot, isFalse);
      expect(state.blackIsBot, isFalse);
      expect(state.isBotAt(.white), isFalse);
      expect(state.isBotAt(.black), isFalse);
    });

    test('whiteIsBot and blackIsBot say which side the computer plays', () {
      final state = decodeRealtimeGameState(const {
        'id': 'g1',
        'whiteIsBot': false,
        'blackIsBot': true,
      });

      expect(state.isBotAt(.white), isFalse);
      expect(state.isBotAt(.black), isTrue);
    });

    test('a seat whose user is the computer is the computer too', () {
      final state = decodeRealtimeGameState(const {
        'id': 'g1',
        'l': {
          'id': 'g1',
          'b': 0,
          's': 'RANDOM',
          'v': 'CLASSIC',
          'tl': 'LIMITED',
          'ty': 'PUBLIC',
          'ra': 'CASUAL',
          'ca': '2026-12-08T10:00:00Z',
          'r': false,
          'wp': {'id': 9, 'n': 'bot', 'bt': true},
          'bp': {'id': 1, 'n': 'winged004'},
        },
      });

      expect(state.isBotAt(.white), isTrue);
      expect(state.isBotAt(.black), isFalse);
    });
  });

  group('the leaderboard row', () {
    Map<String, dynamic> row({bool? isBot}) => {
      'id': 9,
      'nickname': 'bot',
      'games': 0,
      'wins': 0,
      'draws': 0,
      'losses': 0,
      'winPct': 0,
      'presence': 'ONLINE',
      'following': false,
      'isBot': ?isBot,
    };

    test('a row without the flag is a human', () {
      expect(playerModelToEntity(PlayerModel.fromJson(row())).isBot, isFalse);
    });

    test('isBot marks the computer', () {
      expect(
        playerModelToEntity(PlayerModel.fromJson(row(isBot: true))).isBot,
        isTrue,
      );
    });
  });

  group('the top pools', () {
    test('a row without the flags has two humans; one with them says so', () {
      final highlights = watchHighlightsModelToWatchHighlights(
        WatchHighlightsModel.fromJson(const {
          'topPools': [
            {
              'rank': 1,
              'gameId': 'g1',
              'variant': 'CLASSIC',
              'pool': 0,
              'live': true,
            },
            {
              'rank': 2,
              'gameId': 'g2',
              'variant': 'CLASSIC',
              'pool': 0,
              'live': true,
              'blackIsBot': true,
            },
          ],
        }),
      );

      expect(highlights.topPools[0].whiteIsBot, isFalse);
      expect(highlights.topPools[0].blackIsBot, isFalse);
      expect(highlights.topPools[1].blackIsBot, isTrue);
    });
  });

  test('GameState defaults to two humans', () {
    final state = GameState(receivedAt: DateTime(2026, 12, 8));

    expect(state.whiteIsBot, isFalse);
    expect(state.blackIsBot, isFalse);
  });
}
