import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_cta.dart';

/// The one action a tournament page offers.
///
/// Several branches can be true at once — a finished tournament you are
/// eligible for, a full one you are already in — and the order they are checked
/// in is what makes the answer honest rather than merely true.
void main() {
  testWidgets('a finished tournament offers results, never a join', (
    tester,
  ) async {
    await _pump(tester, _tournament(status: TournamentStatus.completed));

    expect(find.text('View full results'), findsOneWidget);
    expect(find.textContaining('Join'), findsNothing);
  });

  testWidgets('a guest is asked to sign in before anything else', (
    tester,
  ) async {
    await _pump(tester, _tournament(), isSignedIn: false);

    expect(find.text('Sign in to join'), findsOneWidget);
  });

  testWidgets('an ineligible player is told why rather than offered a button', (
    tester,
  ) async {
    await _pump(
      tester,
      _tournament(),
      eligibility: _eligibility(isEligible: false),
    );

    expect(find.text('Not eligible yet'), findsOneWidget);
    expect(find.text('See “Who can play” below'), findsOneWidget);
    expect(_isEnabled(tester, 'Not eligible yet'), isFalse);
  });

  testWidgets('a registered player is offered the way out', (tester) async {
    await _pump(
      tester,
      _tournament(me: _me()),
      eligibility: _eligibility(isJoined: true),
    );

    expect(find.text('Leave tournament'), findsOneWidget);
  });

  testWidgets('a running tournament past its late-join deadline is closed', (
    tester,
  ) async {
    await _pump(
      tester,
      _tournament(
        status: TournamentStatus.running,
        lateJoinUntil: DateTime.utc(2026, 8, 5, 19),
        serverNow: DateTime.utc(2026, 8, 5, 19, 30),
      ),
    );

    expect(find.text('Joining closed'), findsOneWidget);
    expect(_isEnabled(tester, 'Joining closed'), isFalse);
  });

  testWidgets('a running tournament inside the window still takes entries', (
    tester,
  ) async {
    await _pump(
      tester,
      _tournament(
        status: TournamentStatus.running,
        lateJoinUntil: DateTime.utc(2026, 8, 5, 20),
        serverNow: DateTime.utc(2026, 8, 5, 19, 30),
      ),
    );

    expect(find.text('Join now'), findsOneWidget);
    expect(
      find.text("Late join is open — you're paired into the next game"),
      findsOneWidget,
    );
  });

  testWidgets('a full tournament refuses before it asks for money', (
    tester,
  ) async {
    await _pump(tester, _tournament(playerCount: 100, maxPlayers: 100));

    expect(find.text('Tournament full'), findsOneWidget);
  });

  testWidgets('a paid entry names the fee on the button', (tester) async {
    await _pump(tester, _tournament(entryFee: 10));

    expect(find.text('Join · entry 10'), findsOneWidget);
  });

  testWidgets('a canceled tournament says so and offers nothing', (
    tester,
  ) async {
    await _pump(tester, _tournament(status: TournamentStatus.canceled));

    expect(find.text('Tournament canceled'), findsOneWidget);
  });
}

bool _isEnabled(WidgetTester tester, String label) {
  final button = tester.widget<GestureDetector>(
    find
        .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
        .first,
  );

  return button.onTap != null;
}

Future<void> _pump(
  WidgetTester tester,
  Tournament tournament, {
  TournamentEligibility? eligibility,
  bool isSignedIn = true,
}) async {
  tester.view.physicalSize = const Size(1400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: TournamentCta(
              tournament: tournament,
              eligibility: eligibility ?? _eligibility(),
              isSignedIn: isSignedIn,
              isBusy: false,
              onJoin: () {},
              onLeave: () {},
              onSignIn: () {},
              onResults: () {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

TournamentEligibility _eligibility({
  bool isEligible = true,
  bool isJoined = false,
}) => TournamentEligibility(
  isEligible: isEligible,
  isJoined: isJoined,
  isLateJoinOpen: true,
  isFull: false,
  requirements: [
    TournamentRequirement(
      key: TournamentRequirementKey.minGames,
      isMet: isEligible,
      current: 12,
      atLeast: 20,
    ),
  ],
);

TournamentMe _me() => const TournamentMe(
  isJoined: true,
  points: 0,
  gamesPlayed: 0,
  isOnFire: false,
  prize: 0,
  seed: 4,
);

Tournament _tournament({
  TournamentStatus status = TournamentStatus.scheduled,
  double entryFee = 0,
  int playerCount = 12,
  int maxPlayers = 100,
  DateTime? lateJoinUntil,
  DateTime? serverNow,
  TournamentMe? me,
}) {
  final now = serverNow ?? DateTime.utc(2026, 8, 5, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: TournamentVisibility.public,
    status: status,
    source: TournamentSource.community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: GameVariant.classic,
    speed: GameSpeedClass.blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
    durationMins: 60,
    playerCount: playerCount,
    maxPlayers: maxPlayers,
    minPlayers: 2,
    boardsLive: 0,
    isRated: true,
    allowsVoice: true,
    recordingMode: TournamentRecordingMode.off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    lateJoinUntil: lateJoinUntil,
    prize: TournamentPrizePool(
      model: entryFee > 0
          ? TournamentPrizeModel.paidEntry
          : TournamentPrizeModel.free,
      pool: entryFee * playerCount,
      entryFee: entryFee,
      rakeBps: 1200,
      places: const [],
      sponsorBoost: 0,
      isEscrowed: entryFee > 0,
      isPaidOut: false,
    ),
    me: me,
    serverNow: now,
  );
}
