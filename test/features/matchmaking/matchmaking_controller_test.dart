import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

void main() {
  test(
    'a fresh client is seeded from the server, not from local state',
    () async {
      // Whatever this tab last did is irrelevant — a reload has to land back in
      // whatever search the player actually has running.
      final repository = _FakeRepository(initial: _searching);
      final container = _container(repository);

      final state = await container.read(matchmakingControllerProvider.future);

      expect(state.phase, MatchmakingPhase.searching);
      expect(repository.currentCalls, 1);
    },
  );

  test('an offer pushed by the other player replaces the search', () async {
    final repository = _FakeRepository(initial: _searching);
    final container = _container(repository);

    await container.read(matchmakingControllerProvider.future);

    // The seeded value resolves before the generator reaches its push
    // subscription; a broadcast stream drops anything sent before that.
    await container.pump();

    repository.push(_proposed);
    await container.pump();

    expect(
      container.read(matchmakingControllerProvider).value?.phase,
      MatchmakingPhase.proposed,
    );
  });

  test(
    'confirming shows the escrow state without waiting for a push',
    () async {
      // The player who pressed the button should not watch a spinner until the
      // server's own broadcast catches up with them.
      final repository = _FakeRepository(
        initial: _proposed,
        onAccept: _awaitingOpponent,
      );

      final container = _container(repository);

      await container.read(matchmakingControllerProvider.future);

      await container.read(matchmakingControllerProvider.notifier).accept('p1');

      expect(
        container.read(matchmakingControllerProvider).value?.phase,
        MatchmakingPhase.awaitingOpponent,
      );
    },
  );

  test(
    'declining drops back to searching rather than out of the flow',
    () async {
      final repository = _FakeRepository(
        initial: _proposed,
        onDecline: _searching,
      );

      final container = _container(repository);

      await container.read(matchmakingControllerProvider.future);

      await container
          .read(matchmakingControllerProvider.notifier)
          .decline('p1');

      expect(
        container.read(matchmakingControllerProvider).value?.phase,
        MatchmakingPhase.searching,
      );
    },
  );

  test('a failed action leaves the live offer on screen', () async {
    // Replacing a counting-down offer with an error card would cost the player
    // the very seconds they are racing.
    final repository = _FakeRepository(
      initial: _proposed,
      isAcceptFailing: true,
    );
    final container = _container(repository);

    await container.read(matchmakingControllerProvider.future);

    await expectLater(
      container.read(matchmakingControllerProvider.notifier).accept('p1'),
      throwsA(isA<Exception>()),
    );

    expect(
      container.read(matchmakingControllerProvider).value?.phase,
      MatchmakingPhase.proposed,
    );
  });

  test('both stakes confirmed hands the client a game to open', () async {
    final repository = _FakeRepository(initial: _proposed);
    final container = _container(repository);

    await container.read(matchmakingControllerProvider.future);
    await container.pump();

    repository.push(const MatchmakingState(phase: .matched, gameId: 'g4me'));

    await container.pump();

    final state = container.read(matchmakingControllerProvider).value;

    expect(state?.phase, MatchmakingPhase.matched);
    expect(state?.gameId, 'g4me');
  });

  test(
    'a search that never started shows the failure, not a spinner',
    () async {
      // Unlike a failed accept, there is no live offer to protect here — and an
      // unhandled rejection left the page on its spinner while the only sign of
      // trouble was a stack trace in the console.
      final repository = _FakeRepository(
        initial: MatchmakingState.idle,
        isStartFailing: true,
      );

      final container = _container(repository);

      await container.read(matchmakingControllerProvider.future);
      await container.pump();

      await container
          .read(matchmakingControllerProvider.notifier)
          .start(Game.smartDefaults());

      expect(container.read(matchmakingControllerProvider).hasError, isTrue);
    },
  );

  test('a signed-out visitor gets no search and no subscription', () async {
    final repository = _FakeRepository(initial: _searching);
    final container = _container(repository, user: null);

    final state = await container.read(matchmakingControllerProvider.future);

    expect(state.phase, MatchmakingPhase.idle);
    expect(repository.currentCalls, 0);
    expect(repository.watchCalls, 0);
  });
}

/// A container wired to [repository], with the controller kept subscribed.
///
/// The controller auto-disposes, so without a standing listener it is torn down
/// between the `await` and the assertion — which is what a real screen's
/// `ref.watch` provides and a bare `read` does not.
ProviderContainer _container(_FakeRepository repository, {User? user = _user}) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => user),
      matchmakingRepositoryProvider.overrideWithValue(repository),
      matchmakingUpdatesRepositoryProvider.overrideWithValue(repository),
    ],
  );

  addTearDown(container.dispose);
  container.listen(matchmakingControllerProvider, (_, _) {});

  return container;
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

final _criteria = MatchmakingCriteria(
  bet: Money.fromNum(10, isoCode: 'USDT'),
  variant: .classic,
  timeLimit: .limited,
  side: .random,
  time: const Duration(minutes: 10),
  timeIncrement: const Duration(seconds: 1),
  recordable: false,
);

final _pairing = MatchmakingPairing(
  id: 'p1',
  opponent: const User(
    id: 2,
    email: 'qwerty56@example.com',
    nickname: 'qwerty56',
  ),
  opponentRating: 1269,
  yourRating: 1486,
  bet: Money.fromNum(10, isoCode: 'USDT'),
  payout: Money.fromNum(19.5, isoCode: 'USDT'),
  expiresAt: DateTime(2026, 8, 10, 12),
  youAccepted: false,
  opponentAccepted: false,
);

final _searching = MatchmakingState(
  phase: .searching,
  criteria: _criteria,
  pool: const MatchmakingPoolStats(searching: 1),
);

final _proposed = MatchmakingState(
  phase: .proposed,
  criteria: _criteria,
  pairing: _pairing,
);

final _awaitingOpponent = MatchmakingState(
  phase: .awaitingOpponent,
  criteria: _criteria,
  pairing: _pairing.copyWith(youAccepted: true),
);

/// One fake covering both halves of the repository, so a test can arrange a
/// server response and a push in the same place.
class _FakeRepository
    implements MatchmakingRepository, MatchmakingUpdatesRepository {
  _FakeRepository({
    required this.initial,
    this.onAccept,
    this.onDecline,
    this.isAcceptFailing = false,
    this.isStartFailing = false,
  });

  final MatchmakingState initial;
  final MatchmakingState? onAccept;
  final MatchmakingState? onDecline;
  final bool isAcceptFailing;
  final bool isStartFailing;

  final _pushes = StreamController<MatchmakingState>.broadcast();

  int currentCalls = 0;
  int watchCalls = 0;

  void push(MatchmakingState state) => _pushes.add(state);

  @override
  Future<MatchmakingState> current() async {
    currentCalls++;

    return initial;
  }

  @override
  Stream<MatchmakingState> watchState(int userId) {
    watchCalls++;

    return _pushes.stream;
  }

  @override
  Future<MatchmakingState> accept(String pairingId) async {
    if (isAcceptFailing) {
      throw Exception('rejected');
    }

    return onAccept ?? initial;
  }

  @override
  Future<MatchmakingState> decline(String pairingId) async =>
      onDecline ?? initial;

  @override
  Future<MatchmakingState> cancelSearch() async => MatchmakingState.idle;

  @override
  Future<MatchmakingState> startSearch(Game draft) async {
    if (isStartFailing) {
      throw Exception('rejected');
    }

    return initial;
  }

  @override
  Future<MatchmakingPoolStats> poolStats(Game draft) async =>
      const MatchmakingPoolStats(searching: 1);
}
