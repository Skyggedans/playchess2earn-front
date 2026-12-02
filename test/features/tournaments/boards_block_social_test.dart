import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_board_votes_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/boards_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/arena_reactions.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/board_vote_row.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

import 'tournament_fixtures.dart';

TournamentBoard _board(int number, {bool isFinished = false}) =>
    TournamentBoard(
      gameId: 'game-$number',
      boardNumber: number,
      white: TournamentBoardPlayer(
        userId: number * 10,
        nickname: 'white$number',
        rating: 2810,
        points: 8,
        rank: 1,
        title: 'GM',
        reputation: 97,
      ),
      black: TournamentBoardPlayer(
        userId: number * 10 + 1,
        nickname: 'black$number',
        rating: 1320,
        points: 2,
        rank: 9,
        reputation: 41,
      ),
      startedAt: fixtureNow,
      isFinished: isFinished,
      watchers: 214,
    );

/// Every board card speaks the live card's language (tour2-social.jsx): each
/// player with their title, rating and public reputation, the room's reactions
/// under the board, and a "Watch board" call with how many are already there.
void main() {
  testWidgets('each player carries a title, a rating and a pill', (
    tester,
  ) async {
    await _pump(tester, [_board(1)]);

    expect(find.byType(TitleBadge), findsOneWidget);
    expect(find.widgetWithText(TitleBadge, 'GM'), findsOneWidget);
    expect(find.textContaining('2810'), findsOneWidget);
    expect(find.textContaining('1320'), findsOneWidget);

    final pills = tester
        .widgetList<ReputationPill>(find.byType(ReputationPill))
        .toList();

    expect(pills, hasLength(2));
    expect(find.text('97'), findsOneWidget);
    expect(find.text('41'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an untitled player with no reputation on the wire claims none', (
    tester,
  ) async {
    await _pump(tester, [
      TournamentBoard(
        gameId: 'game-1',
        boardNumber: 1,
        white: const TournamentBoardPlayer(
          userId: 1,
          nickname: 'white1',
          rating: 1500,
          points: 0,
        ),
        black: const TournamentBoardPlayer(
          userId: 2,
          nickname: 'black1',
          rating: 1500,
          points: 0,
        ),
        startedAt: fixtureNow,
        isFinished: false,
      ),
    ]);

    expect(find.byType(TitleBadge), findsNothing);
    expect(find.byType(ReputationPill), findsNothing);
  });

  testWidgets('every live board has the reactions and a Watch board call', (
    tester,
  ) async {
    await _pump(tester, [_board(1), _board(2)]);

    expect(find.byType(ArenaReactionBar), findsNWidgets(2));
    expect(find.text('Watch board'), findsNWidgets(2));
    expect(find.text('214 watching'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    // The call sits inside its own card's width.
    final call = find.text('Watch board').first;
    final card = find.ancestor(of: call, matching: find.byType(InkWell)).last;

    expect(
      tester.getRect(call).right,
      lessThanOrEqualTo(tester.getRect(card).right),
    );
  });

  testWidgets('Watch board opens the game', (tester) async {
    await _pump(tester, [_board(1)]);

    final call = find.text('Watch board');

    await tester.ensureVisible(call);
    await tester.tap(call);
    await tester.pumpAndSettle();

    expect(find.text('game page game-1'), findsOneWidget);
  });

  testWidgets('a board whose game is over has nothing to react to', (
    tester,
  ) async {
    await _pump(tester, [_board(1, isFinished: true)]);

    expect(find.byType(ArenaReactionBar), findsNothing);
    expect(find.byType(BoardVoteRow), findsNothing);
    expect(find.text('Watch board'), findsNothing);
  });

  testWidgets('a live board asks who wins between the reactions and the call', (
    tester,
  ) async {
    await _pump(tester, [_board(1)]);

    expect(find.byType(BoardVoteRow), findsOneWidget);
    expect(find.text('WHO WINS?'), findsOneWidget);
    expect(
      tester.getRect(find.byType(ArenaReactionBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(BoardVoteRow)).top),
    );
    expect(
      tester.getRect(find.byType(BoardVoteRow)).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Watch board')).top),
    );
  });
}

Future<void> _pump(WidgetTester tester, List<TournamentBoard> boards) async {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: SingleChildScrollView(
            child: BoardsBlock(tournamentId: 'tourney000001'),
          ),
        ),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('game page ${state.pathParameters['id']}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tournamentBoardsProvider.overrideWith((ref, id) async => boards),
        tournamentProvider.overrideWith2(
          (_) => _FakeTournament(tournamentFixture()),
        ),
        sessionAccessTokenProvider.overrideWithValue(null),
        currentUserProvider.overrideWith((ref) async => null),
        getBoardVotesUseCaseProvider.overrideWithValue(
          GetBoardVotesUseCase(repository: _NoVotes()),
        ),
        boardVoteCountsProvider.overrideWith((ref, id) => const Stream.empty()),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

class _NoVotes implements TournamentVotesRepository {
  @override
  Future<List<BoardVoteTally>> getVotes(String tournamentId) async => [];

  @override
  Future<BoardVoteTally> vote({
    required String tournamentId,
    required String gameId,
    required BoardVotePick pick,
  }) => throw UnimplementedError();
}

class _FakeTournament extends TournamentNotifier {
  _FakeTournament(this._tournament);

  final Tournament _tournament;

  @override
  Future<Tournament> build(String tournamentId) async => _tournament;
}
