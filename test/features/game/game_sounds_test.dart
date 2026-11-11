import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_sound_effects.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';

const _gameId = 'g1';

GameState _board(List<String> sans, {GameStatus status = .inProgress}) =>
    GameState(
      receivedAt: DateTime(2026, 11, 11),
      id: _gameId,
      status: status,
      history: [
        for (final (index, san) in sans.indexed)
          Move(number: index + 1, san: san),
      ].lock,
    );

/// A game feed a test pushes states into.
class _Feed extends GameStateFeed {
  _Feed(this._states);

  final Stream<GameState> _states;

  @override
  Stream<GameState> build(String gameId) => _states;
}

class _Heard implements GameSoundPlayer {
  final sounds = <GameSound>[];

  @override
  Future<void> play(GameSound sound) async => sounds.add(sound);
}

/// The board's sounds (EG-733). "Move sounds" was a setting that nothing
/// read: the project could not play a sound at all.
void main() {
  group('the sound for a change of the board', () {
    test('a piece set down, a piece taken, a check', () {
      final before = _board(['e4', 'd5']);

      expect(
        gameSoundFor(previous: before, next: _board(['e4', 'd5', 'Nf3'])),
        GameSound.move,
      );
      expect(
        gameSoundFor(previous: before, next: _board(['e4', 'd5', 'exd5'])),
        GameSound.capture,
      );
      expect(
        gameSoundFor(previous: before, next: _board(['e4', 'd5', 'Bb5+'])),
        GameSound.check,
      );
    });

    test('the end of the game outranks the move that ended it', () {
      expect(
        gameSoundFor(
          previous: _board(['f3', 'e5', 'g4']),
          next: _board(['f3', 'e5', 'g4', 'Qh4#'], status: .finished),
        ),
        GameSound.end,
      );
    });

    test('a page that has just opened a game hears nothing', () {
      expect(gameSoundFor(previous: null, next: _board(['e4', 'e5'])), isNull);
    });

    test('a snapshot catching up, a takeback and a frame that moved nothing '
        'are silent', () {
      final before = _board(['e4', 'e5']);

      expect(
        gameSoundFor(
          previous: before,
          next: _board(['e4', 'e5', 'Nf3', 'Nc6']),
        ),
        isNull,
      );
      expect(gameSoundFor(previous: before, next: _board(['e4'])), isNull);
      expect(
        gameSoundFor(previous: before, next: _board(['e4', 'e5'])),
        isNull,
      );
    });

    test('a finished game that is still finished does not end twice', () {
      final over = _board(['f3', 'e5', 'g4', 'Qh4#'], status: .finished);

      expect(gameSoundFor(previous: over, next: over), isNull);
    });
  });

  group('on a game page', () {
    Future<_Heard> pump(
      WidgetTester tester,
      StreamController<GameState> states, {
      required bool areSoundsOn,
    }) async {
      final heard = _Heard();

      // Not awaited: see `arena_board_call_test.dart`.
      addTearDown(() => unawaited(states.close()));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameStateFeedProvider(
              _gameId,
            ).overrideWith(() => _Feed(states.stream)),
            gameSoundPlayerProvider.overrideWithValue(heard),
            areMoveSoundsOnProvider.overrideWithValue(areSoundsOn),
          ],
          child: const MaterialApp(
            home: GameSoundEffects(gameId: _gameId, child: Text('the board')),
          ),
        ),
      );

      await tester.pump();

      return heard;
    }

    testWidgets('a move that lands is heard', (tester) async {
      final states = StreamController<GameState>();
      final heard = await pump(tester, states, areSoundsOn: true);

      states.add(_board(['e4']));
      await tester.pump();
      states.add(_board(['e4', 'e5']));
      await tester.pump();

      expect(heard.sounds, [GameSound.move]);
      expect(find.text('the board'), findsOneWidget);
    });

    testWidgets('with "Move sounds" off the board is silent', (tester) async {
      final states = StreamController<GameState>();
      final heard = await pump(tester, states, areSoundsOn: false);

      states.add(_board(['e4']));
      await tester.pump();
      states.add(_board(['e4', 'e5']));
      await tester.pump();

      expect(heard.sounds, isEmpty);
    });
  });
}
