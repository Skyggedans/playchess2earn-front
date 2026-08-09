import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/cancel_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/organizer_block.dart';

/// The organizer's confirmation dialog, pumped under two nested navigators.
///
/// That nesting is the whole point: the app runs its pages inside a shell
/// navigator, while `showDialog` defaults to the root one. A dialog button that
/// pops the wrong navigator therefore takes the page down with it instead of
/// the dialog — invisible in a single-navigator test, fatal in the app.
void main() {
  testWidgets('confirming the cancel dismisses the dialog, not the page', (
    tester,
  ) async {
    final cancel = _FakeCancelTournamentUseCase();

    await _pump(tester, cancel);

    await tester.tap(find.text('Cancel tournament'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel this tournament?'), findsOneWidget);

    await tester.tap(find.text('Cancel it'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel this tournament?'), findsNothing);
    expect(cancel.wasCalled, isTrue);
    expect(find.text('You organize this tournament'), findsOneWidget);
  });

  testWidgets('backing out dismisses the dialog and cancels nothing', (
    tester,
  ) async {
    final cancel = _FakeCancelTournamentUseCase();

    await _pump(tester, cancel);

    await tester.tap(find.text('Cancel tournament'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel this tournament?'), findsNothing);
    expect(cancel.wasCalled, isFalse);
    expect(find.text('You organize this tournament'), findsOneWidget);
  });
}

class _FakeCancelTournamentUseCase implements CancelTournamentUseCase {
  var wasCalled = false;

  @override
  Future<Tournament> call(String tournamentId) async {
    wasCalled = true;

    return _tournament(status: .canceled);
  }
}

Future<void> _pump(WidgetTester tester, CancelTournamentUseCase cancel) async {
  tester.view.physicalSize = const Size(1400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [cancelTournamentUseCaseProvider.overrideWithValue(cancel)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          // Stands in for the app's shell navigator: nested inside the one
          // MaterialApp owns, and holding the page the block lives on.
          home: Navigator(
            onGenerateInitialRoutes: (navigator, initialRoute) => [
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('shell root')),
              ),
              MaterialPageRoute<void>(
                builder: (_) =>
                    Scaffold(body: OrganizerBlock(tournament: _tournament())),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Tournament _tournament({TournamentStatus status = TournamentStatus.scheduled}) {
  final now = DateTime.utc(2026, 8, 5, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: .public,
    status: status,
    source: .community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: GameVariant.classic,
    speed: GameSpeedClass.blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
    durationMins: 60,
    playerCount: 12,
    maxPlayers: 100,
    minPlayers: 2,
    boardsLive: 0,
    isRated: true,
    allowsVoice: true,
    recordingMode: .off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    prize: const TournamentPrizePool(
      model: .free,
      pool: 0,
      entryFee: 0,
      rakeBps: 1200,
      places: [],
      sponsorBoost: 0,
      isEscrowed: false,
      isPaidOut: false,
    ),
    serverNow: now,
  );
}
