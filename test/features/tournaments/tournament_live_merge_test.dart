import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_position_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';

/// The live arena's presentation: what a row shows once the arena has scored,
/// and what the viewer's own block claims about their prospects.
void main() {
  testWidgets('the score chips replay what the server actually paid', (
    tester,
  ) async {
    // 2, 2, then 4 — the third is doubled because the streak lit after the
    // second win. The client never recomputes this; it renders what it was
    // told, because only the server knows which multiplier applied.
    // The points total is deliberately not 2 or 4, so the chips are the only
    // thing these finders can be matching.
    await _pumpRow(tester, _standing(lastScores: const [2, 2, 4], points: 8));

    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a long run collapses the oldest games into a count', (
    tester,
  ) async {
    await _pumpRow(
      tester,
      _standing(lastScores: List<int>.filled(12, 2), points: 24),
    );

    expect(find.text('+4'), findsOneWidget);
  });

  testWidgets('a player on a streak is flagged', (tester) async {
    await _pumpRow(tester, _standing(isOnFire: true));

    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
  });

  testWidgets('my position shows the prize when the viewer is in the zone', (
    tester,
  ) async {
    await _pumpPosition(tester, _me(prize: 250));

    expect(find.text('On course for'.toUpperCase()), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
  });

  testWidgets('my position shows the gap the server computed, not a guess', (
    tester,
  ) async {
    await _pumpPosition(tester, _me(pointsToPrizeZone: 7));

    expect(find.text('To reach the prizes'.toUpperCase()), findsOneWidget);
    expect(find.text('7 pts'), findsOneWidget);
  });

  testWidgets('my position claims nothing when there is no prize zone', (
    tester,
  ) async {
    await _pumpPosition(tester, _me());

    expect(find.text('To reach the prizes'.toUpperCase()), findsNothing);
    expect(find.text('On course for'.toUpperCase()), findsNothing);
  });
}

Future<void> _pumpRow(WidgetTester tester, TournamentStanding standing) async {
  await _pump(
    tester,
    StandingsRow(standing: standing, avatar: const SizedBox(width: 28)),
  );
}

Future<void> _pumpPosition(WidgetTester tester, TournamentMe me) async {
  await _pump(tester, MyPositionBlock(tournament: _tournament(me: me)));
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

TournamentStanding _standing({
  List<int> lastScores = const [2],
  int points = 2,
  bool isOnFire = false,
}) => TournamentStanding(
  rank: 1,
  userId: 7,
  nickname: 'winged004',
  rating: 1467,
  reputation: 80,
  points: points,
  gamesPlayed: lastScores.length,
  isOnFire: isOnFire,
  lastScores: lastScores,
  prize: 0,
  isMe: false,
);

TournamentMe _me({double prize = 0, int? pointsToPrizeZone}) => TournamentMe(
  isJoined: true,
  points: 24,
  gamesPlayed: 8,
  isOnFire: false,
  prize: prize,
  rank: 6,
  pointsToPrizeZone: pointsToPrizeZone,
);

Tournament _tournament({required TournamentMe me}) {
  final now = DateTime.utc(2026, 8, 5, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: TournamentVisibility.public,
    status: TournamentStatus.running,
    source: TournamentSource.community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: GameVariant.classic,
    speed: GameSpeedClass.blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.subtract(const Duration(minutes: 20)),
    endsAt: now.add(const Duration(minutes: 40)),
    durationMins: 60,
    playerCount: 254,
    maxPlayers: 400,
    minPlayers: 2,
    boardsLive: 23,
    isRated: true,
    allowsVoice: true,
    recordingMode: TournamentRecordingMode.off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    prize: const TournamentPrizePool(
      model: TournamentPrizeModel.free,
      pool: 0,
      entryFee: 0,
      rakeBps: 0,
      places: [],
      sponsorBoost: 0,
      isEscrowed: false,
      isPaidOut: false,
    ),
    me: me,
    serverNow: now,
  );
}
