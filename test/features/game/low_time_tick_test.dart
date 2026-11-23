import 'package:clock/clock.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/sounds/game_sound_output.dart';
import 'package:playchess2earn/src/features/game/data/sounds/preferred_game_sound_player.dart';
import 'package:playchess2earn/src/features/game/domain/clock/low_time.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_sound_effects.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

const _gameId = 'g1';

final _at = DateTime(2026, 11, 11, 12);

/// White to move with [left] on the clock as of [since], seen by [ownSide].
GameState _board({
  required Duration left,
  DateTime? since,
  GameSide? ownSide = .white,
  GameSide currentSide = .white,
  GameStatus status = .inProgress,
  int plies = 4,
}) => GameState(
  receivedAt: since ?? _at,
  id: _gameId,
  status: status,
  currentSide: currentSide,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  whitePlayerTime: left,
  blackPlayerTime: const Duration(minutes: 3),
  lobbyGame: Game.defaults().copyWith(timeLimit: .limited),
  history: [
    for (var ply = 1; ply <= plies; ply++) Move(number: ply, san: 'e4'),
  ].lock,
);

class _Feed extends GameStateFeed {
  _Feed(this._state);

  final GameState _state;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_state);
}

class _Heard implements GameSoundPlayer {
  final sounds = <GameSound>[];

  @override
  Future<void> play(GameSound sound) async => sounds.add(sound);
}

/// A speaker that keeps every file it was asked to play.
class _Speaker implements GameSoundOutput {
  final assets = <String>[];

  @override
  Future<void> play(String asset, {required double volume}) async =>
      assets.add(asset);
}

class _Page extends HookConsumerWidget {
  const _Page();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useLowTimeTick(ref, _gameId);

    return const SizedBox();
  }
}

/// The last ten seconds of your own clock (EG-733): the seconds are heard, so
/// a player looking at the board knows without looking away.
void main() {
  group('the second to tick at', () {
    test('counts down the last ten seconds of the clock that is running', () {
      final board = _board(left: const Duration(seconds: 12));

      expect(lowTimeSecondOf(board, _at), isNull);
      expect(lowTimeSecondOf(board, _at.add(const Duration(seconds: 2))), 10);
      expect(
        lowTimeSecondOf(board, _at.add(const Duration(milliseconds: 11500))),
        1,
      );
      expect(
        lowTimeSecondOf(board, _at.add(const Duration(seconds: 12))),
        isNull,
      );
    });

    test(
      'is nobody else\'s clock: not the opponent\'s, not a spectator\'s',
      () {
        const left = Duration(seconds: 5);

        expect(
          lowTimeSecondOf(_board(left: left, ownSide: .black), _at),
          isNull,
        );
        expect(lowTimeSecondOf(_board(left: left, ownSide: null), _at), isNull);
      },
    );

    test('waits for the clock to start, and stops with the game', () {
      const left = Duration(seconds: 5);

      // Nobody is charged until both sides have moved.
      expect(lowTimeSecondOf(_board(left: left, plies: 1), _at), isNull);
      expect(
        lowTimeSecondOf(_board(left: left, status: .timedOut), _at),
        isNull,
      );
    });
  });

  group('the pulse of a clock in its last seconds', () {
    test('beats once a second, and only inside the last ten', () {
      expect(isLowTimeBeat(const Duration(milliseconds: 9800)), isFalse);
      expect(isLowTimeBeat(const Duration(milliseconds: 9300)), isTrue);
      expect(isLowTimeBeat(const Duration(milliseconds: 800)), isFalse);
      expect(isLowTimeBeat(const Duration(milliseconds: 300)), isTrue);
    });

    test('a clock with time on it, or with none left, is steady', () {
      expect(isLowTimeBeat(const Duration(milliseconds: 10300)), isFalse);
      expect(
        isLowTimeBeat(const Duration(minutes: 3, milliseconds: 300)),
        isFalse,
      );
      expect(isLowTimeBeat(Duration.zero), isFalse);
    });
  });

  group('on the game page', () {
    Future<void> pumpWith(
      WidgetTester tester,
      GameState board,
      GameSoundPlayer player,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameStateFeedProvider(_gameId).overrideWith(() => _Feed(board)),
            gameSoundPlayerProvider.overrideWithValue(player),
          ],
          child: const _Page(),
        ),
      );

      await tester.pump();
    }

    Future<_Heard> pump(WidgetTester tester, GameState board) async {
      final heard = _Heard();

      await pumpWith(tester, board, heard);

      return heard;
    }

    testWidgets('each of the last seconds is heard once', (tester) async {
      final heard = await pump(
        tester,
        _board(left: const Duration(seconds: 3), since: clock.now()),
      );

      await tester.pump(const Duration(seconds: 5));

      expect(heard.sounds, [GameSound.tick, GameSound.tick, GameSound.tick]);
    });

    testWidgets('a clock with minutes on it is silent', (tester) async {
      final heard = await pump(
        tester,
        _board(left: const Duration(minutes: 2), since: clock.now()),
      );

      await tester.pump(const Duration(seconds: 5));

      expect(heard.sounds, isEmpty);
    });

    testWidgets('the Off set silences the seconds too', (tester) async {
      final speaker = _Speaker();

      await pumpWith(
        tester,
        _board(left: const Duration(seconds: 3), since: clock.now()),
        PreferredGameSoundPlayer(
          output: speaker,
          preference: () => const GameSoundPreference(soundSet: .off),
        ),
      );

      await tester.pump(const Duration(seconds: 5));

      expect(speaker.assets, isEmpty);
    });
  });
}
