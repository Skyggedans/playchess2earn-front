// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/game/application/chess/board_fen.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The golden frames of `test/fixtures/frames/`, replayed through the real
/// feed — the harness the fixtures' README describes.
///
/// Each line's `frame` is read the way the STOMP channel reads it —
/// `StompGameStateModel.fromJson`, then the data layer's mapper — and handed
/// to `GameStateFeed` in publication order. After every frame the client's
/// board must be the frame's (the ranks, the side to move, and the hands
/// where the frame has them) and hold as many plies as the frame names; by
/// the end nothing may have needed the desync repair, and the state must be
/// the manifest's `expect`. Frames for the `/errors` topic are not the
/// feed's, and are left out.
const _fixtures = 'test/fixtures/frames';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository(this.variant);

  final GameVariant variant;
  final frames = StreamController<GameState>.broadcast();

  @override
  Future<Game> getById(String id) async =>
      Game.defaults().copyWith(id: id, variant: variant);

  @override
  Stream<GameState> watchState() => frames.stream;

  @override
  void requestSnapshot() {}
}

/// A fixture: its frames as the wire carried them, and what they must add up to.
class _Fixture {
  _Fixture(this.gameId) {
    final manifest =
        jsonDecode(File('$_fixtures/$gameId.manifest.json').readAsStringSync())
            as Map<String, dynamic>;

    me = manifest['me'] as String?;
    expected = manifest['expect'] as Map<String, dynamic>;
    frames = File('$_fixtures/$gameId.jsonl')
        .readAsLinesSync()
        .where((line) => line.trim().isNotEmpty)
        .map((line) => jsonDecode(line) as Map<String, dynamic>)
        .where((line) => line['dest'] == '/topic/game/$gameId')
        .map((line) => _read(line['frame'] as Map<String, dynamic>))
        .toList();
  }

  final String gameId;
  late final String? me;
  late final Map<String, dynamic> expected;
  late final List<GameState> frames;

  GameVariant get variant =>
      frames.map((f) => f.lobbyGame?.variant).nonNulls.firstOrNull ?? .classic;
}

GameState _read(Map<String, dynamic> json) =>
    stompGameStateModelToGameState(StompGameStateModel.fromJson(json));

/// Every fixture the directory holds, by game id.
List<String> _fixtureIds() =>
    Directory(_fixtures)
        .listSync()
        .map((entry) => entry.uri.pathSegments.last)
        .where((name) => name.endsWith('.manifest.json'))
        .map((name) => name.replaceAll('.manifest.json', ''))
        .toList()
      ..sort();

Future<void> _settle() async {
  for (final _ in Iterable<int>.generate(5)) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Replays [fixture] and checks the invariants after every frame; returns
/// the state the last frame left.
Future<GameState> _replay(_Fixture fixture) async {
  final repository = _FakeGameRepository(fixture.variant);
  final sink = _RecordingSink();
  final me = fixture.me;

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith(
        (ref) async => me == null ? null : User(id: 1, nickname: me),
      ),
      gameRepositoryProvider(fixture.gameId).overrideWithValue(repository),
      clientErrorSinkProvider.overrideWithValue(sink),
      walletBalanceProvider.overrideWith(
        (ref) async => const WalletBalance(
          availableUsd: 0,
          pendingUsd: 0,
          currency: 'USDT',
        ),
      ),
    ],
  );

  try {
    container.listen(gameStateFeedProvider(fixture.gameId), (_, _) {});
    await _settle();

    GameState current() {
      final feed = container.read(gameStateFeedProvider(fixture.gameId));

      if (feed.hasError) {
        fail('${fixture.gameId}: the feed failed: ${feed.error}');
      }

      return feed.requireValue;
    }

    for (final (index, frame) in fixture.frames.indexed) {
      repository.frames.add(frame);
      await _settle();

      final state = current();
      final where = '${fixture.gameId}, frame $index';
      final serverFen = frame.fen;

      if (serverFen != null &&
          frame.currentRoundNumber == state.currentRoundNumber) {
        expect(boardOf(state.fen!), boardOf(serverFen), reason: where);

        final serverPockets = pocketsOfFen(serverFen);

        if (serverPockets != null) {
          expect(pocketsOfFen(state.fen!), serverPockets, reason: where);
        }
      }

      final plies = frame.moves.isNotEmpty
          ? frame.moves.length
          : frame.lastMove?.number;

      if (plies != null) {
        expect(state.history.length, plies, reason: where);
      }
    }

    expect(
      sink.reports.where((r) => r.source == 'game:frames'),
      isEmpty,
      reason: '${fixture.gameId}: the board needed the desync repair',
    );

    return current();
  } finally {
    await repository.frames.close();
    container.dispose();
  }
}

/// The manifest's `expect`, checked against the state the replay ended on.
/// Wire enums are read through the same model the frames are.
void _expectManifest(_Fixture fixture, GameState state) {
  final expected = fixture.expected;
  final wire = _read({'s': expected['status'], 'w': expected['winnerSide']});

  expect(state.status, wire.status, reason: 'status');
  expect(state.winnerSide, wire.winnerSide, reason: 'winnerSide');
  expect(state.currentRoundNumber, expected['currentRoundNumber']);
  expect(state.history.length, expected['plies'], reason: 'plies');
  expect(state.whitePlayerScore, expected['whitePlayerScore']);
  expect(state.blackPlayerScore, expected['blackPlayerScore']);

  // Whose side the signed-in player has at the end: every rematch swaps the
  // seats (EG-501), so a client that kept round 1's would be on the other.
  final ownSide = expected['ownSide'] as String?;

  if (ownSide != null) {
    expect(
      state.ownSide,
      GameSide.values.byName(ownSide.toLowerCase()),
      reason: 'ownSide',
    );
  }

  final pockets = expected['pockets'] as String?;

  if (pockets != null) {
    expect(pocketsOfFen(state.fen!), pocketsOfFen('8/8/8/8/8/8/8/8/$pockets'));
  }
}

void main() {
  for (final gameId in _fixtureIds()) {
    test('$gameId replays through the feed with no desync', () async {
      final fixture = _Fixture(gameId);

      _expectManifest(fixture, await _replay(fixture));
    });
  }

  // Every drop comes twice — its own frame, then the evaluation that repeats
  // it under the same ply — and the frames before a rematch repeat the last
  // one again. The board plays each once: the invariants above hold after
  // every frame, and the hands on the way are the rules' own.
  test(
    'GR-DROP-04: a crazyhouse series whose every drop is repeated replays each drop once',
    () async {
      final fixture = _Fixture('zhDrops1');
      final dropFrames = fixture.frames.where(
        (f) => f.lastMove?.uci?.contains('@') ?? false,
      );

      expect(dropFrames.length, greaterThan(8));

      final end = await _replay(fixture);

      _expectManifest(fixture, end);
      expect(end.history.last.san, 'P@f7#');
    },
  );
}
