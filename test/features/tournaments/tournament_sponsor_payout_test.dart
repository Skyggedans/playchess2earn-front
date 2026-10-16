import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_sponsor_block.dart';

/// The payout line in the sponsor's card.
///
/// It tells the public what an event's missions have really paid, so it must
/// appear only when there is something true to say — money paid, or a
/// campaign that has ended — and never as a row of zeros.
void main() {
  testWidgets('the line shows what was paid today and in total', (
    tester,
  ) async {
    await _pump(
      tester,
      const MissionPayoutSummary(
        claimedToday: 3,
        paidToday: 150,
        paidTotal: 1250.5,
        players: 1042,
      ),
    );

    expect(
      find.text('◎150 paid today · ◎1,250.50 to 1,042 players in total'),
      findsOneWidget,
    );
    expect(find.text('Event missions only.'), findsOneWidget);
    expect(find.byKey(E2eKeys.tournamentSponsorPayouts), findsOneWidget);
  });

  testWidgets('nothing paid and not closed draws no line', (tester) async {
    await _pump(
      tester,
      const MissionPayoutSummary(
        claimedToday: 0,
        paidToday: 0,
        paidTotal: 0,
        players: 0,
      ),
    );

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.byKey(E2eKeys.tournamentSponsorPayouts), findsNothing);
    expect(find.text('Event missions only.'), findsNothing);
  });

  testWidgets('a closed campaign says the missions ended', (tester) async {
    await _pump(
      tester,
      const MissionPayoutSummary(
        claimedToday: 0,
        paidToday: 0,
        paidTotal: 400,
        players: 8,
        isClosed: true,
      ),
    );

    expect(
      find.text('Missions ended · ◎400 paid to 8 players'),
      findsOneWidget,
    );
    expect(find.byKey(E2eKeys.tournamentSponsorPayouts), findsOneWidget);
  });

  testWidgets('a closed campaign that paid nothing still says it ended', (
    tester,
  ) async {
    await _pump(
      tester,
      const MissionPayoutSummary(
        claimedToday: 0,
        paidToday: 0,
        paidTotal: 0,
        players: 0,
        isClosed: true,
      ),
    );

    expect(find.text('Missions ended · ◎0 paid to 0 players'), findsOneWidget);
  });

  testWidgets('a failed read leaves the card without the line', (tester) async {
    await _pump(tester, null);

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.byKey(E2eKeys.tournamentSponsorPayouts), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, MissionPayoutSummary? summary) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => _Repository(summary)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: TournamentSponsorBlock(tournament: _tournament()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Answers the one read the card makes; null stands for a server that failed.
class _Repository extends Fake implements SponsorRepository {
  _Repository(this._summary);

  final MissionPayoutSummary? _summary;

  @override
  Future<MissionPayoutSummary> missionPayoutSummary(String tournamentId) async {
    final summary = _summary;

    if (summary == null) throw StateError('server down');

    return summary;
  }
}

Tournament _tournament() {
  final now = DateTime.utc(2026, 8, 23, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: .public,
    status: .scheduled,
    source: .community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: .classic,
    speed: .blitz,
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
    sponsorName: 'Nordwing',
    sponsorAccent: '#c9d645',
    sponsorSlug: 'nordwing',
    prize: const TournamentPrizePool(
      model: .free,
      pool: 500,
      entryFee: 0,
      rakeBps: 1200,
      places: [],
      sponsorBoost: 500,
      isEscrowed: true,
      isPaidOut: false,
    ),
    serverNow: now,
  );
}
