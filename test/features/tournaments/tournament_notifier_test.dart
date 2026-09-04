import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_use_case.dart';

import 'tournament_fixtures.dart';

/// The page's own provider, which now listens to the arena.
///
/// Before this it was a one-shot read: whatever the server said at page open
/// was what the header showed until somebody reloaded. These tests pin the two
/// things that made the fix subtle — a frame arriving *during* the REST round
/// trip, and the refresh contract the page's `AsyncValue.when` depends on.
void main() {
  const id = 'tourney000001';

  ProviderContainer containerWith({
    required Future<Tournament> snapshot,
    required Stream<TournamentLiveStandings> frames,
  }) {
    final container = ProviderContainer(
      overrides: [
        getTournamentUseCaseProvider.overrideWith(
          (ref) => GetTournamentUseCase(repository: _StubRepository(snapshot)),
        ),
        tournamentLiveControllerProvider(
          id,
        ).overrideWith(() => _FakeLiveController(frames)),
      ],
    );

    addTearDown(container.dispose);

    return container;
  }

  test('a frame after the snapshot lands moves the header', () async {
    final frames = StreamController<TournamentLiveStandings>();

    final container = containerWith(
      snapshot: Future.value(tournamentFixture(playerCount: 254)),
      frames: frames.stream,
    );

    container.listen(tournamentProvider(id), (_, _) {});

    expect(
      (await container.read(tournamentProvider(id).future)).playerCount,
      254,
    );

    frames.add(liveFrameFixture(playerCount: 300));
    await Future<void>.delayed(Duration.zero);

    expect(container.read(tournamentProvider(id)).value?.playerCount, 300);

    await frames.close();
  });

  test('a frame that arrives during the read is not lost', () async {
    // The window the null guard cannot cover: the listener fires while `state`
    // is still building, so the frame has to be picked up again afterwards.
    final container = containerWith(
      snapshot: Future.delayed(
        const Duration(milliseconds: 20),
        () => tournamentFixture(playerCount: 254),
      ),
      frames: Stream.value(liveFrameFixture(playerCount: 300)),
    );

    container.listen(tournamentProvider(id), (_, _) {});

    final tournament = await container.read(tournamentProvider(id).future);

    expect(tournament.playerCount, 300);
  });

  test('a stale value stays readable while a refresh is in flight', () async {
    // The page branches on `detail.when(loading:, error:, data:)` and turns a
    // not-found error into its own screen. Losing the previous value on every
    // invalidate would flash that whole branch.
    final container = containerWith(
      snapshot: Future.value(tournamentFixture()),
      frames: const Stream.empty(),
    );

    container.listen(tournamentProvider(id), (_, _) {});
    await container.read(tournamentProvider(id).future);

    container.invalidate(tournamentProvider(id));

    expect(container.read(tournamentProvider(id)).value, isNotNull);
  });
}

/// Feeds the arena's frames from the test rather than from a socket.
class _FakeLiveController extends TournamentLiveController {
  _FakeLiveController(this._frames);

  final Stream<TournamentLiveStandings> _frames;

  @override
  Stream<TournamentLiveStandings> build(String tournamentId) => _frames;
}

/// Only `getTournament` is ever reached; the rest would be noise.
class _StubRepository implements TournamentsRepository {
  _StubRepository(this._tournament);

  final Future<Tournament> _tournament;

  @override
  Future<Tournament> getTournament(String tournamentId) => _tournament;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
