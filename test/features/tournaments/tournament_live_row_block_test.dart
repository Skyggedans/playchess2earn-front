import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_live_row_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lobby_brand_band.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/sponsor_tag.dart';

import '../../support/pump_at.dart';
import 'tournament_fixtures.dart';

/// The launch storyboard's seventh frame: the event as the lobby draws it —
/// the brand's band, the row with its tag, and "N joined · pool".
void main() {
  const id = 'tourney000001';

  Future<void> pump(
    WidgetTester tester,
    Future<Tournament> Function() snapshot,
  ) => pumpAtWidth(
    tester,
    900,
    const TournamentLiveRowBlock(tournamentId: id),
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        getTournamentUseCaseProvider.overrideWith(
          (ref) => GetTournamentUseCase(repository: _StubRepository(snapshot)),
        ),
        tournamentLiveControllerProvider(id).overrideWith(_NoFrames.new),
      ],
      child: shell,
    ),
  );

  testWidgets('a sponsored event gets its band, its tag and the tally', (
    tester,
  ) async {
    await pump(
      tester,
      () => Future.value(
        tournamentFixture(
          sponsorName: 'NORDWING',
          sponsorAccent: '#c9d645',
          sponsorSlug: 'nordwing',
          playerCount: 118,
          prize: 1350,
        ),
      ),
    );

    expect(find.byType(LobbyBrandBand), findsOneWidget);
    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.byType(SponsorTag), findsOneWidget);
    expect(find.text('118 joined · pool'), findsOneWidget);
    expect(find.byType(CoinAmount), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an event nobody sponsors is just the row', (tester) async {
    await pump(tester, () => Future.value(tournamentFixture(playerCount: 3)));

    expect(find.byType(LobbyBrandBand), findsNothing);
    expect(find.byType(SponsorTag), findsNothing);
    expect(find.text('3 joined · pool'), findsOneWidget);
  });

  testWidgets('a row that could not load says nothing', (tester) async {
    // Built only when asked for, so nothing is thrown before there is a listener.
    await pump(tester, () => Future.error(StateError('offline')));

    expect(find.byType(LobbyBrandBand), findsNothing);
    expect(find.textContaining('joined'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

/// Only `getTournament` is ever reached; the rest would be noise.
class _StubRepository implements TournamentsRepository {
  _StubRepository(this._tournament);

  final Future<Tournament> Function() _tournament;

  @override
  Future<Tournament> getTournament(String tournamentId) => _tournament();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// No arena frames — the snapshot is the whole story here.
class _NoFrames extends TournamentLiveController {
  @override
  Stream<TournamentLiveStandings> build(String tournamentId) =>
      const Stream.empty();
}
