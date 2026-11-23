// A move the player makes is on their board the moment it is made: the piece
// stays where it was put, the last-move squares light up, the sound plays and
// the clocks swap. The server's echo, a round trip later, then only confirms
// it — the same ply played again changes nothing and is not heard twice —
// while a refusal, a snapshot without the move or another move at that ply
// puts the server's board back (EG-798). On a clock with an increment the
// mover's clock gains it at once, as the server credits it, so the echo
// confirms the figure instead of moving it (EG-805).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/game_errors_provider.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_refusal_listener.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';

/// Black, the player looking.
const _bob = User(id: 2, nickname: 'bob');

/// White, the player looking in the promotion test.
const _alice = User(id: 1, nickname: 'alice');

const _e4 = Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4');
const _e5 = Move(number: 2, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5');
const _c5 = Move(number: 2, from: 'c7', to: 'c5', san: 'c5', uci: 'c7c5');

/// The board after 1.e4 e5, as bishop writes it, to the side to move.
const _boardAfterE5 = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w';

/// The board after 1.e4, to the side to move.
const _boardAfterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b';

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository(this._variant);

  final GameVariant _variant;
  final frames = StreamController<GameState>.broadcast();
  var snapshots = 0;

  @override
  Future<Game> getById(String id) async =>
      Game.defaults().copyWith(id: id, variant: _variant);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() => snapshots++;
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  final moves = <(String, int?)>[];

  @override
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    int? number,
    int? round,
  }) => moves.add((uci, number));

  @override
  void drop(PieceRole role, String square, {int? number, int? round}) =>
      moves.add(('${role.name}@$square', number));
}

/// The snapshot the server pushes on SUBSCRIBE: every ply of the round, and
/// alice white, bob black.
GameState _snapshot(List<Move> moves, {String? startFen}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 11, 23, 12),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: moves.length.isEven ? .white : .black,
  whitePlayerNickname: 'alice',
  blackPlayerNickname: 'bob',
  moves: moves,
  lastMove: moves.lastOrNull,
  startFen: startFen,
);

/// The short frame that follows a move, or an evaluation of it: the last move
/// alone.
GameState _moveFrame(Move move) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 11, 23, 12, 1),
  status: .inProgress,
  currentRoundNumber: 1,
  currentSide: move.number!.isEven ? .white : .black,
  lastMove: move,
);

/// The board part of a FEN and the side to move: what the player sees.
String? _boardOf(GameState? state) => state?.fen?.split(' ').take(2).join(' ');

typedef _Harness = ({
  _FakeGameRepository repository,
  _RecordingCommands commands,
  ProviderContainer container,
  List<GameState> states,
});

_Harness _harness({User player = _bob, GameVariant variant = .classic}) {
  final repository = _FakeGameRepository(variant);
  final commands = _RecordingCommands();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => player),
      gameErrorsProvider.overrideWith((ref) => const Stream.empty()),
      gameRepositoryProvider(_gameId).overrideWithValue(repository),
      walletBalanceProvider.overrideWith(
        (ref) async => const WalletBalance(
          availableUsd: 0,
          pendingUsd: 0,
          currency: 'USDT',
        ),
      ),
      gameCommandsUseCaseProvider(_gameId).overrideWith(
        (ref) => GameCommandsUseCase(gameCommandRepository: commands),
      ),
    ],
  );

  final states = <GameState>[];

  addTearDown(container.dispose);
  addTearDown(repository.frames.close);

  // Kept alive the way the page keeps them: the board block watches the
  // controller, the sound effects listen to the feed.
  final controller = container.listen(
    gameControllerProvider(_gameId),
    (_, _) {},
  );

  final feed = container.listen(gameStateFeedProvider(_gameId), (_, next) {
    if (next.hasValue) states.add(next.requireValue);
  });

  addTearDown(controller.close);
  addTearDown(feed.close);

  return (
    repository: repository,
    commands: commands,
    container: container,
    states: states,
  );
}

Future<void> _connected(_Harness harness) async {
  while (!harness.repository.frames.hasListener) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Lets the feed take a frame in: it does so across several async steps, and
/// the controller re-emits it one step later.
Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(50)) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Plays [frames] in and waits for the controller to hold [plies].
Future<void> _deliver(
  _Harness harness,
  List<GameState> frames, {
  required int plies,
}) async {
  await _connected(harness);

  for (final frame in frames) {
    harness.repository.frames.add(frame);
    await _settle();
  }

  final held = harness.container.read(gameControllerProvider(_gameId)).value;

  expect(held?.history.length, plies, reason: 'the board never caught up');
}

GameState? _feed(_Harness harness) =>
    harness.container.read(gameStateFeedProvider(_gameId)).value;

GameController _controller(_Harness harness) =>
    harness.container.read(gameControllerProvider(_gameId).notifier);

/// The sounds the page would have made over the states the feed went
/// through, as `listenForGameSounds` picks them.
List<GameSound> _sounds(List<GameState> states) => states.indexed
    .skip(1)
    .map((e) => gameSoundFor(previous: states[e.$1 - 1], next: e.$2))
    .nonNulls
    .toList();

/// The sounds from the board after white's 1.e4 on: black's own reply's.
List<GameSound> _soundsFromE4(List<GameState> states) =>
    _sounds(states.skipWhile((state) => state.history.isEmpty).toList());

void main() {
  group('my own move', () {
    test('is on the board before the server has answered it', () async {
      final harness = _harness();

      await _deliver(harness, [_snapshot(const []), _moveFrame(_e4)], plies: 1);

      await _controller(harness).move('e7', 'e5', 'e7e5');
      await Future<void>.delayed(Duration.zero);

      final shown = _feed(harness);

      expect(harness.commands.moves, [('e7e5', 2)]);
      expect(_boardOf(shown), _boardAfterE5);
      expect(shown?.history.length, 2);
      expect(shown?.lastMove?.from, 'e7');
      expect(shown?.lastMove?.to, 'e5');
      expect(shown?.currentSide, GameSide.white);
      expect(_soundsFromE4(harness.states), [GameSound.move]);
    });

    test('stops my clock and starts the opponent\'s', () async {
      final harness = _harness();

      await _deliver(harness, [
        _snapshot(const [_e4]).copyWith(
          lobbyGame: Game.defaults().copyWith(
            id: _gameId,
            timeLimit: .limited,
            time: const Duration(minutes: 3),
          ),
          whitePlayerTime: const Duration(minutes: 3),
          blackPlayerTime: const Duration(minutes: 3),
        ),
      ], plies: 1);

      final before = DateTime.now();

      await _controller(harness).move('e7', 'e5', 'e7e5');
      await Future<void>.delayed(Duration.zero);

      final shown = _feed(harness);

      expect(shown?.currentSide, GameSide.white);
      expect(
        shown?.timersUpdatedAt?.isBefore(before),
        isFalse,
        reason: "white's clock runs from the move on",
      );
    });

    test(
      'confirmed by the server, changes nothing and is not heard twice',
      () async {
        final harness = _harness();

        await _deliver(harness, [
          _snapshot(const []),
          _moveFrame(_e4),
        ], plies: 1);

        await _controller(harness).move('e7', 'e5', 'e7e5');
        await Future<void>.delayed(Duration.zero);

        final ahead = _feed(harness);

        harness.repository.frames.add(_moveFrame(_e5));
        await _settle();

        final confirmed = _feed(harness);

        expect(_boardOf(confirmed), _boardOf(ahead));
        expect(confirmed?.history.length, 2);
        expect(confirmed?.lastMove?.uci, 'e7e5');
        expect(
          harness.states
              .skipWhile((state) => state.history.length < 2)
              .map(_boardOf)
              .toSet(),
          {_boardAfterE5},
          reason: 'the board never went back to the position before the move',
        );
        expect(_soundsFromE4(harness.states), [GameSound.move]);
      },
    );

    test(
      'stays on the board through a frame that has not reached it yet',
      () async {
        // The evaluation of white's 1.e4 can land after black has replied: it
        // still names ply 1, and says nothing about black's move.
        final harness = _harness();

        await _deliver(harness, [
          _snapshot(const []),
          _moveFrame(_e4),
        ], plies: 1);

        await _controller(harness).move('e7', 'e5', 'e7e5');
        await Future<void>.delayed(Duration.zero);

        harness.repository.frames.add(_moveFrame(_e4));
        await _settle();

        expect(_boardOf(_feed(harness)), _boardAfterE5);
        expect(
          harness.repository.snapshots,
          0,
          reason: 'the board is not out of step',
        );
      },
    );

    test('is taken back by a snapshot that does not have it', () async {
      final harness = _harness();

      await _deliver(harness, [_snapshot(const []), _moveFrame(_e4)], plies: 1);

      await _controller(harness).move('e7', 'e5', 'e7e5');
      await Future<void>.delayed(Duration.zero);

      harness.repository.frames.add(_snapshot(const [_e4]));
      await _settle();

      final shown = _feed(harness);

      expect(_boardOf(shown), _boardAfterE4);
      expect(shown?.history.length, 1);
      expect(shown?.currentSide, GameSide.black);
    });

    test(
      'gives way to the move the server says was played at that ply',
      () async {
        final harness = _harness();

        await _deliver(harness, [
          _snapshot(const []),
          _moveFrame(_e4),
        ], plies: 1);

        await _controller(harness).move('e7', 'e5', 'e7e5');
        await Future<void>.delayed(Duration.zero);

        harness.repository.frames.add(_moveFrame(_c5));
        await _settle();

        final shown = _feed(harness);

        expect(shown?.history.length, 2);
        expect(shown?.lastMove?.uci, 'c7c5');
        expect(
          _boardOf(shown),
          'rnbqkbnr/pp1ppppp/8/2p5/4P3/8/PPPP1PPP/RNBQKBNR w',
        );
      },
    );

    test('a promotion is shown with the piece chosen', () async {
      final harness = _harness(player: _alice);

      await _deliver(harness, [
        _snapshot(const [], startFen: '8/4P3/8/8/8/8/k7/4K3 w - - 0 1'),
      ], plies: 0);

      await _controller(
        harness,
      ).move('e7', 'e8', 'e7e8q', promotion: .whiteQueen);
      await Future<void>.delayed(Duration.zero);

      expect(_boardOf(_feed(harness)), '4Q3/8/8/8/8/8/k7/4K3 b');
    });

    test('a crazyhouse drop is shown on its square', () async {
      // 1.e4 d5 2.exd5 Qxd5 3.Nc3: black holds the pawn it took back.
      final harness = _harness(variant: .crazyHouse);

      await _deliver(harness, [
        _snapshot(const [
          _e4,
          Move(number: 2, from: 'd7', to: 'd5', san: 'd5', uci: 'd7d5'),
          Move(number: 3, from: 'e4', to: 'd5', san: 'exd5', uci: 'e4d5'),
          Move(number: 4, from: 'd8', to: 'd5', san: 'Qxd5', uci: 'd8d5'),
          Move(number: 5, from: 'b1', to: 'c3', san: 'Nc3', uci: 'b1c3'),
        ]),
      ], plies: 5);

      await _controller(harness).drop(.pawn, 'e6');
      await Future<void>.delayed(Duration.zero);

      final shown = _feed(harness);

      expect(shown?.history.length, 6);
      expect(shown?.lastMove?.to, 'e6');
      expect(_boardOf(shown), startsWith('rnb1kbnr/ppp1pppp/4p3/3q4/'));
    });
  });

  group('my own move on a clock with an increment', () {
    const nf3 = Move(number: 3, from: 'g1', to: 'f3', san: 'Nf3', uci: 'g1f3');
    const nc6 = Move(number: 4, from: 'b8', to: 'c6', san: 'Nc6', uci: 'b8c6');
    const three = Duration(minutes: 3);
    const halfASecond = Duration(milliseconds: 500);

    /// A 3+[increment] round with [moves] played and both clocks at 3:00.
    GameState clocked(List<Move> moves, Duration increment) =>
        _snapshot(moves).copyWith(
          receivedAt: DateTime.now(),
          lobbyGame: Game.defaults().copyWith(
            id: _gameId,
            timeLimit: .limited,
            time: three,
            timeIncrement: increment,
          ),
          whitePlayerTime: three,
          blackPlayerTime: three,
        );

    Matcher about(Duration expected) => predicate<Duration?>(
      (time) =>
          time != null && time <= expected && time > expected - halfASecond,
      'within half a second under $expected',
    );

    test('3+2: my clock gains the 2 s the moment I move', () async {
      final harness = _harness();

      await _deliver(harness, [
        clocked(const [_e4, _e5, nf3], const Duration(seconds: 2)),
      ], plies: 3);

      await _controller(harness).move('b8', 'c6', 'b8c6');
      await Future<void>.delayed(Duration.zero);

      expect(
        _feed(harness)?.blackPlayerTime,
        about(const Duration(minutes: 3, seconds: 2)),
      );
    });

    test('3+2: the echo of the same figure moves nothing', () async {
      final harness = _harness();

      await _deliver(harness, [
        clocked(const [_e4, _e5, nf3], const Duration(seconds: 2)),
      ], plies: 3);

      await _controller(harness).move('b8', 'c6', 'b8c6');
      await Future<void>.delayed(Duration.zero);

      final ahead = _feed(harness)!.blackPlayerTime;

      expect(ahead, about(const Duration(minutes: 3, seconds: 2)));

      harness.repository.frames.add(
        _moveFrame(
          nc6,
        ).copyWith(whitePlayerTime: three, blackPlayerTime: ahead),
      );
      await _settle();

      final confirmed = _feed(harness);

      expect(confirmed?.history.length, 4);
      expect(confirmed?.blackPlayerTime, ahead);
      expect(
        harness.states
            .skipWhile((state) => state.history.length < 4)
            .map((state) => state.blackPlayerTime),
        everyElement(ahead),
        reason: 'the clock never jumped on the confirm',
      );
    });

    test('3+0: my clock keeps what it had', () async {
      final harness = _harness();

      await _deliver(harness, [
        clocked(const [_e4, _e5, nf3], Duration.zero),
      ], plies: 3);

      await _controller(harness).move('b8', 'c6', 'b8c6');
      await Future<void>.delayed(Duration.zero);

      expect(_feed(harness)?.blackPlayerTime, about(three));
    });

    test('3+2: the first reply earns nothing, no clock runs yet', () async {
      final harness = _harness();

      await _deliver(harness, [
        clocked(const [_e4], const Duration(seconds: 2)),
      ], plies: 1);

      await _controller(harness).move('e7', 'e5', 'e7e5');
      await Future<void>.delayed(Duration.zero);

      expect(_feed(harness)?.blackPlayerTime, three);
    });
  });

  test("a spectator's board waits for the server", () async {
    final harness = _harness(player: const User(id: 3, nickname: 'carol'));

    await _deliver(harness, [_snapshot(const []), _moveFrame(_e4)], plies: 1);

    await _controller(harness).move('e7', 'e5', 'e7e5');
    await Future<void>.delayed(Duration.zero);

    expect(_boardOf(_feed(harness)), _boardAfterE4);
  });

  testWidgets('a refused move is taken back at once', (tester) async {
    final repository = _FakeGameRepository(.classic);
    final commands = _RecordingCommands();
    final refusals = StreamController<StompException>.broadcast();

    addTearDown(refusals.close);
    addTearDown(repository.frames.close);

    late WidgetRef pageRef;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => _bob),
          gameErrorsProvider.overrideWith((ref) => refusals.stream),
          gameRepositoryProvider(_gameId).overrideWithValue(repository),
          walletBalanceProvider.overrideWith(
            (ref) async => const WalletBalance(
              availableUsd: 0,
              pendingUsd: 0,
              currency: 'USDT',
            ),
          ),
          gameCommandsUseCaseProvider(_gameId).overrideWith(
            (ref) => GameCommandsUseCase(gameCommandRepository: commands),
          ),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  pageRef = ref;
                  ref.watch(gameControllerProvider(_gameId));

                  return const GameRefusalListener(gameId: _gameId);
                },
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> settle() async {
      await tester.runAsync(_settle);
      await tester.pump();
    }

    await settle();
    repository.frames.add(_snapshot(const []));
    await settle();
    repository.frames.add(_moveFrame(_e4));
    await settle();

    final feed = gameStateFeedProvider(_gameId);

    await pageRef
        .read(gameControllerProvider(_gameId).notifier)
        .move('e7', 'e5', 'e7e5');
    await settle();

    expect(_boardOf(pageRef.read(feed).value), _boardAfterE5);

    refusals.add(StompException(.moveNotValid, 'refused'));
    await settle();

    final shown = pageRef.read(feed).value;

    expect(_boardOf(shown), _boardAfterE4);
    expect(shown?.history.length, 1);
    expect(shown?.currentSide, GameSide.black);

    await tester.pump(const Duration(seconds: 5));
  });
}
