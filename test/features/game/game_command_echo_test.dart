// Every command names the round it was sent in, and an answer to an offer
// names the offer it answers — both as the last frame named them. The server
// refuses a command for a round the board has left, and an answer naming
// another offer than the one standing: that is how a late copy is told from a
// fresh command once the board has come back round to where the command is
// valid again (EG-478). The controller reads both off the board the real feed
// built; the wire keys are `rn` and `oid`. This is the client's half of
// docs/game-rules.md GR-INTER-17 and GR-INTER-18.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _gameId = 'g1';

/// The wire, without the wire: frames go in through [frames], the lobby
/// record the feed loads first is a plain classic board.
class _FakeGameRepository implements GameRepository {
  final frames = StreamController<GameState>.broadcast();

  @override
  Future<Game> getById(String id) async => Game.defaults().copyWith(id: id);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() {}
}

/// A command as the repository was asked for it, and what it named.
typedef _Sent = ({String command, String? offerId, int? round});

class _RecordingCommands extends Fake implements GameCommandRepository {
  final sent = <_Sent>[];

  void _record(String command, {String? offerId, int? round}) =>
      sent.add((command: command, offerId: offerId, round: round));

  @override
  void abort({int? round}) => _record('abort', round: round);

  @override
  void acceptDraw({String? offerId, int? round}) =>
      _record('acceptDraw', offerId: offerId, round: round);

  @override
  void acceptRematch({String? offerId, int? round}) =>
      _record('acceptRematch', offerId: offerId, round: round);

  @override
  void acceptRevertMove({String? offerId, int? round}) =>
      _record('acceptRevertMove', offerId: offerId, round: round);

  @override
  void declineDraw({String? offerId, int? round}) =>
      _record('declineDraw', offerId: offerId, round: round);

  @override
  void declineRematch({String? offerId, int? round}) =>
      _record('declineRematch', offerId: offerId, round: round);

  @override
  void declineRevertMove({String? offerId, int? round}) =>
      _record('declineRevertMove', offerId: offerId, round: round);

  @override
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    int? number,
    int? round,
  }) => _record('move', round: round);

  @override
  void drop(PieceRole role, String square, {int? number, int? round}) =>
      _record('drop', round: round);

  @override
  void offerDraw({int? round}) => _record('offerDraw', round: round);

  @override
  void offerRematch({int? round}) => _record('offerRematch', round: round);

  @override
  void offerRevertMove({int? round}) =>
      _record('offerRevertMove', round: round);

  @override
  void resign({int? round}) => _record('resign', round: round);

  @override
  void addTime({int? round}) => _record('addTime', round: round);
}

/// A frame of round [round] in [status], with the offer [offerId] by
/// [offerer] standing when one is named.
GameState _frame({
  required int round,
  required GameStatus status,
  String? offerer,
  String? offerId,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 10, 1, 19),
  status: status,
  ownSide: .black,
  isSpectator: false,
  currentRoundNumber: round,
  currentSide: .white,
  offerNickname: offerer,
  offerId: offerId,
);

/// Waits until the controller's own state — the one the commands read —
/// [holds]; the feed applies a frame across several async steps and the
/// controller re-emits it one more step later.
Future<void> _untilController(
  ProviderContainer container,
  bool Function(GameState) holds,
) async {
  for (final _ in Iterable<int>.generate(200)) {
    final held = container.read(gameControllerProvider(_gameId)).value;

    if (held != null && holds(held)) return;

    await Future<void>.delayed(Duration.zero);
  }

  fail('the controller never held the frame it was sent');
}

void main() {
  late _FakeGameRepository repository;
  late _RecordingCommands commands;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeGameRepository();
    commands = _RecordingCommands();
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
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

    addTearDown(container.dispose);
    addTearDown(repository.frames.close);
    // The controller is autoDispose: a subscription keeps it alive from the
    // first frame to the command, the way the board block does.
    final subscription = container.listen(
      gameControllerProvider(_gameId),
      (_, _) {},
    );

    addTearDown(subscription.close);
  });

  /// The feed subscribes to the wire only once the lobby record has loaded; a
  /// frame pushed into the broadcast stream before that is nobody's.
  Future<void> connected() async {
    while (!repository.frames.hasListener) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  GameController controller() =>
      container.read(gameControllerProvider(_gameId).notifier);

  test('GR-INTER-17: an answer names the offer it answers', () async {
    await connected();
    repository.frames.add(
      _frame(round: 1, status: .drawOffered, offerer: 'alice', offerId: 'o-1'),
    );
    await _untilController(container, (state) => state.offerId == 'o-1');

    controller()
      ..acceptDraw()
      ..declineDraw()
      ..acceptRevertMove()
      ..declineRevertMove()
      ..acceptRematch()
      ..declineRematch();

    expect(commands.sent, const [
      (command: 'acceptDraw', offerId: 'o-1', round: 1),
      (command: 'declineDraw', offerId: 'o-1', round: 1),
      (command: 'acceptRevertMove', offerId: 'o-1', round: 1),
      (command: 'declineRevertMove', offerId: 'o-1', round: 1),
      (command: 'acceptRematch', offerId: 'o-1', round: 1),
      (command: 'declineRematch', offerId: 'o-1', round: 1),
    ]);
  });

  test('GR-INTER-18: every command names the round it was sent in', () async {
    await connected();
    repository.frames.add(_frame(round: 2, status: .inProgress));
    await _untilController(container, (state) => state.currentRoundNumber == 2);

    controller()
      ..abort()
      ..resign()
      ..addTime()
      ..offerDraw()
      ..offerRevertMove()
      ..offerRematch()
      ..acceptDraw();
    await controller().move('e2', 'e4', 'e2e4');
    await controller().drop(.pawn, 'e3');

    expect(commands.sent.map((sent) => (sent.command, sent.round)), const [
      ('abort', 2),
      ('resign', 2),
      ('addTime', 2),
      ('offerDraw', 2),
      ('offerRevertMove', 2),
      ('offerRematch', 2),
      ('acceptDraw', 2),
      ('move', 2),
      ('drop', 2),
    ]);
  });

  test('once the offer has gone, an answer names none', () async {
    // A decline that crossed the opponent's withdrawal names nothing rather
    // than the offer that is gone; the board's state refuses it as before.
    await connected();
    repository.frames.add(
      _frame(round: 1, status: .drawOffered, offerer: 'alice', offerId: 'o-1'),
    );
    await _untilController(container, (state) => state.offerId == 'o-1');
    repository.frames.add(_frame(round: 1, status: .inProgress));
    await _untilController(container, (state) => state.offerId == null);

    controller().declineDraw();

    expect(commands.sent.single, (
      command: 'declineDraw',
      offerId: null,
      round: 1,
    ));
  });

  test('before the first frame a command names nothing', () async {
    // Nothing to name yet: the server takes an unnamed round and offer as
    // they come.
    controller()
      ..resign()
      ..acceptDraw();

    expect(commands.sent, const [
      (command: 'resign', offerId: null, round: null),
      (command: 'acceptDraw', offerId: null, round: null),
    ]);
  });
}
