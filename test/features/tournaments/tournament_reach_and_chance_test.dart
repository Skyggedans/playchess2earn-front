import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_position_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/sponsor_reach_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_chat_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/chat_channel_tabs.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';

/// The four figures that used to have nowhere to come from.
void main() {
  group('prize chance', () {
    testWidgets('the dial is drawn when the server has estimated one', (
      tester,
    ) async {
      await _pump(
        tester,
        MyPositionBlock(tournament: _tournament(prizeChance: 62)),
      );

      expect(find.byType(Ring), findsOneWidget);
      expect(find.text('62%'), findsOneWidget);
      // Named as an estimate on the card itself: it is a projection of the
      // player's own pace, not a probability anybody has computed.
      expect(find.text('Estimated from your pace and the time left'), findsOne);
    });

    testWidgets('and left out entirely when it has not', (tester) async {
      // Null means the arena is not running, or nothing pays. Drawing a zero
      // ring there would read as "you have no chance" rather than "there is no
      // question yet".
      await _pump(tester, MyPositionBlock(tournament: _tournament()));

      expect(find.byType(Ring), findsNothing);
    });
  });

  group('sponsor reach', () {
    testWidgets('every figure the panel promises is on it', (tester) async {
      await _pump(
        tester,
        const SponsorReachBlock(tournamentId: 'tourney000001'),
        reach: const TournamentReach(
          pageViewsToday: 12480,
          peakViewers: 214,
          viewersNow: 28,
          chatOnline: 312,
          playerCount: 96,
          boardsLive: 23,
          moneyInPlay: 4820,
        ),
      );

      expect(find.text('12480'), findsOneWidget);
      expect(find.text('214'), findsOneWidget);
      expect(find.text('28 watching now'), findsOneWidget);
      expect(find.text('312'), findsOneWidget);
      expect(find.text('4,820'), findsOneWidget);
      // The panel says so out loud, because it is: nothing on it identifies
      // anyone, and the numbers are all countable from the page.
      expect(find.text('Public'), findsOneWidget);
    });
  });

  group('titles', () {
    testWidgets('a proven title rides beside the name in the standings', (
      tester,
    ) async {
      // 716, not 1200: beside the chat rail the page hands this row less than
      // the phone breakpoint even on a 1440px desktop, and the badge has to
      // survive that.
      await _pump(
        tester,
        SizedBox(
          width: 716,
          child: StandingsRow(
            standing: _standing(title: 'GM', place: 1),
            avatar: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.byType(TitleBadge), findsOneWidget);
      expect(find.text('GM'), findsOneWidget);
      expect(find.text('Champion'), findsOneWidget);
      expect(find.text('grasevandir'), findsOneWidget);
    });

    testWidgets('the name wins the phone, and the badge steps aside', (
      tester,
    ) async {
      // At 390px the rank, avatar, badge, champion pill, heart and points left
      // the name nothing at all — a row naming a title but not who holds it.
      await _pump(
        tester,
        SizedBox(
          width: 340,
          child: StandingsRow(
            standing: _standing(title: 'GM'),
            avatar: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('grasevandir'), findsOneWidget);
      expect(find.byType(TitleBadge), findsNothing);
    });

    testWidgets('the champion keeps their name too', (tester) async {
      // The worst case of the same squeeze: title, champion pill, heart and
      // points on the one row whose name matters most.
      await _pump(
        tester,
        SizedBox(
          width: 340,
          child: StandingsRow(
            standing: _standing(title: 'GM', place: 1),
            avatar: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('grasevandir'), findsOneWidget);
      expect(find.text('Champion'), findsNothing);
    });

    testWidgets('and nothing is drawn for a player without one', (
      tester,
    ) async {
      await _pump(
        tester,
        StandingsRow(standing: _standing(), avatar: const SizedBox.shrink()),
      );

      expect(find.byType(TitleBadge), findsNothing);
    });
  });

  group('chat presence', () {
    testWidgets('the room is never empty to the person reading it', (
      tester,
    ) async {
      // The server counts the room when the page is read, which is before this
      // browser's own subscription has reached it. A tournament that is over
      // never sends another frame to correct it, so the header would sit at
      // nothing while somebody was plainly there.
      await _pump(
        tester,
        const TournamentChatBlock(tournamentId: 'tourney000001', isLive: false),
      );

      expect(find.text('1 online'), findsOneWidget);
    });
  });

  group('chat channels', () {
    testWidgets('each tab carries its own headcount', (tester) async {
      await _pump(
        tester,
        ChatChannelTabs(
          boards: const [(number: 1, watchers: 12), (number: 2, watchers: 3)],
          arenaOnline: 40,
          selected: null,
          onSelect: (_) {},
        ),
      );

      // The arena's count and a board's are different rooms, so the tabs must
      // not repeat one number three times.
      expect(find.text('40'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('an empty board draws no zero', (tester) async {
      await _pump(
        tester,
        ChatChannelTabs(
          boards: const [(number: 1, watchers: 0)],
          selected: null,
          onSelect: (_) {},
        ),
      );

      expect(find.text('0'), findsNothing);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  TournamentReach? reach,
}) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (reach != null)
          tournamentReachProvider(
            'tourney000001',
          ).overrideWith((ref) async => reach),
      ],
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

TournamentStanding _standing({String? title, int? place}) => TournamentStanding(
  rank: 3,
  userId: 7,
  nickname: 'grasevandir',
  rating: 1840,
  reputation: 90,
  points: 14,
  gamesPlayed: 7,
  isOnFire: false,
  lastScores: const [2, 0, 2],
  prize: 0,
  isMe: false,
  place: place,
  title: title,
);

Tournament _tournament({int? prizeChance}) {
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
    playerCount: 96,
    maxPlayers: 100,
    minPlayers: 2,
    boardsLive: 23,
    isRated: true,
    allowsVoice: false,
    recordingMode: TournamentRecordingMode.off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    prize: const TournamentPrizePool(
      model: TournamentPrizeModel.free,
      pool: 0,
      entryFee: 0,
      rakeBps: 1200,
      places: [],
      sponsorBoost: 0,
      isEscrowed: false,
      isPaidOut: false,
    ),
    me: TournamentMe(
      isJoined: true,
      points: 14,
      gamesPlayed: 7,
      isOnFire: false,
      prize: 0,
      rank: 12,
      pointsToPrizeZone: 6,
      prizeChance: prizeChance,
    ),
    serverNow: now,
  );
}
