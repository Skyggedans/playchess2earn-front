import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/sounds/game_sound_output.dart';
import 'package:playchess2earn/src/features/game/data/sounds/preferred_game_sound_player.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_sound_effects.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/settings_fixture.dart';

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

/// A speaker that keeps every file it was asked to play.
class _Speaker implements GameSoundOutput {
  final assets = <String>[];

  @override
  Future<void> play(String asset, {required double volume}) async =>
      assets.add(asset);
}

const _player = User(id: 1, nickname: 'alice');

/// The board's sounds (EG-733). "Move sounds" was a setting that nothing
/// read: the project could not play a sound at all. Since the sets (EG-801)
/// the Off set is the one switch, and the account flag silences nothing
/// (EG-805).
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
    /// The page over a board fed by [states], for a signed-in player whose
    /// account flag "Move sounds" reads [isAccountFlagOn] and whose device
    /// plays [soundSet]: what reaches the speaker is recorded by asset.
    Future<List<String>> pump(
      WidgetTester tester,
      StreamController<GameState> states, {
      required GameSoundSet soundSet,
      bool isAccountFlagOn = true,
    }) async {
      final played = _Speaker();

      // Not awaited: see `arena_board_call_test.dart`.
      addTearDown(() => unawaited(states.close()));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) async => _player),
            settingsRepositoryProvider.overrideWithValue(
              StubSettingsRepository(
                userSettingsFixture.copyWith(moveSounds: isAccountFlagOn),
              ),
            ),
            gameStateFeedProvider(
              _gameId,
            ).overrideWith(() => _Feed(states.stream)),
            gameSoundPlayerProvider.overrideWithValue(
              PreferredGameSoundPlayer(
                output: played,
                preference: () => GameSoundPreference(soundSet: soundSet),
              ),
            ),
          ],
          child: const MaterialApp(
            home: GameSoundEffects(gameId: _gameId, child: Text('the board')),
          ),
        ),
      );

      // The account's settings in hand before the first move lands, as on a
      // page opened by a signed-in player.
      final container = ProviderScope.containerOf(
        tester.element(find.text('the board')),
      );

      await tester.runAsync(() => container.read(userSettingsProvider.future));
      await tester.pump();

      return played.assets;
    }

    Future<void> playE5(
      WidgetTester tester,
      StreamController<GameState> states,
    ) async {
      states.add(_board(['e4']));
      await tester.pump();
      states.add(_board(['e4', 'e5']));
      await tester.pump();
    }

    testWidgets('a move that lands is heard', (tester) async {
      final states = StreamController<GameState>();
      final played = await pump(tester, states, soundSet: .minimal);

      await playE5(tester, states);

      expect(played, hasLength(1));
      expect(find.text('the board'), findsOneWidget);
    });

    testWidgets(
      'the account flag "Move sounds" off does not silence a chosen set',
      (tester) async {
        // The flag has no control since the sets came (EG-801): an account
        // whose server row says false heard nothing whatever it picked
        // (EG-805).
        final states = StreamController<GameState>();
        final played = await pump(
          tester,
          states,
          soundSet: .minimal,
          isAccountFlagOn: false,
        );

        await playE5(tester, states);

        expect(played, hasLength(1));
      },
    );

    testWidgets('the Off set is what silences the board', (tester) async {
      final states = StreamController<GameState>();
      final played = await pump(tester, states, soundSet: .off);

      await playE5(tester, states);

      expect(played, isEmpty);
    });
  });
}
