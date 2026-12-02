import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/cast_board_vote_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_board_votes_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/board_vote_row.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'tournament_fixtures.dart';

const _tournamentId = 'tourney000001';
const _gameId = 'game-1';
const _whiteId = 10;
const _blackId = 11;

final _board = TournamentBoard(
  gameId: _gameId,
  boardNumber: 1,
  white: const TournamentBoardPlayer(
    userId: _whiteId,
    nickname: 'white1',
    rating: 2000,
    points: 4,
  ),
  black: const TournamentBoardPlayer(
    userId: _blackId,
    nickname: 'black1',
    rating: 1900,
    points: 2,
  ),
  startedAt: fixtureNow,
  isFinished: false,
);

/// "Who wins?" under a live board (EG-870, tour2-social.jsx `VoteRow`): the
/// crowd picks a side, and whoever has picked — or sits at the board — sees
/// how the room split.
void main() {
  testWidgets('before a pick: the question, three picks and the count', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _Repository(
        tallies: [const BoardVoteTally(gameId: _gameId, white: 3, black: 3)],
      ),
    );

    expect(find.text('WHO WINS?'), findsOneWidget);
    expect(find.text('White'), findsOneWidget);
    expect(find.text('Draw'), findsOneWidget);
    expect(find.text('Black'), findsOneWidget);
    expect(find.text('6 votes'), findsOneWidget);
    expect(find.byKey(BoardVoteRow.barKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a board nobody has voted on yet is still asked about', (
    tester,
  ) async {
    await _pump(tester, repository: _Repository(tallies: const []));

    expect(find.text('WHO WINS?'), findsOneWidget);
    expect(find.text('0 votes'), findsOneWidget);
  });

  testWidgets('after a pick: the split as a bar, the legend and the tick', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _Repository(
        tallies: [
          const BoardVoteTally(
            gameId: _gameId,
            white: 3,
            draw: 1,
            black: 2,
            mine: .white,
          ),
        ],
      ),
    );

    expect(find.text('CROWD · 6'), findsOneWidget);
    expect(
      find.text('W 50 · D 17 · B 33 — ✓ White', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Draw'), findsNothing);

    final bar = tester.getSize(find.byKey(BoardVoteRow.barKey));

    expect(bar.height, 8);
    expect(bar.width, greaterThan(100));

    Size segment(BoardVotePick pick) =>
        tester.getSize(find.byKey(BoardVoteRow.segmentKey(pick)));

    expect(
      segment(.white).width,
      moreOrLessEquals(bar.width * 3 / 6, epsilon: 1),
    );
    expect(
      segment(.draw).width,
      moreOrLessEquals(bar.width * 1 / 6, epsilon: 1),
    );
    expect(
      segment(.black).width,
      moreOrLessEquals(bar.width * 2 / 6, epsilon: 1),
    );
    expect(segment(.white).height, 8);
    expect(segment(.black).height, 8);
  });

  testWidgets('a player at the board sees the split and cannot pick', (
    tester,
  ) async {
    await _pump(
      tester,
      viewerId: _blackId,
      repository: _Repository(
        tallies: [const BoardVoteTally(gameId: _gameId, white: 2, black: 2)],
      ),
    );

    expect(find.text('CROWD · 4'), findsOneWidget);
    expect(find.text('W 50 · D 0 · B 50'), findsOneWidget);
    expect(find.text('White'), findsNothing);
    expect(find.text('WHO WINS?'), findsNothing);
    expect(
      tester.getSize(find.byKey(BoardVoteRow.segmentKey(.white))).width,
      greaterThan(0),
    );
    expect(find.byKey(BoardVoteRow.segmentKey(.draw)), findsNothing);
  });

  testWidgets('with no votes the bar is its empty track', (tester) async {
    await _pump(tester, viewerId: _whiteId, repository: _Repository());

    expect(find.text('CROWD · 0'), findsOneWidget);
    expect(find.text('W 0 · D 0 · B 0'), findsOneWidget);
    expect(tester.getSize(find.byKey(BoardVoteRow.barKey)).height, 8);
    expect(
      find.descendant(
        of: find.byKey(BoardVoteRow.barKey),
        matching: find.byKey(BoardVoteRow.segmentKey(.white)),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a guest who picks is sent to sign in', (tester) async {
    final repository = _Repository();
    var asked = 0;

    await _pump(
      tester,
      token: null,
      repository: repository,
      onSignIn: () => asked++,
    );

    expect(find.text('WHO WINS?'), findsOneWidget);

    await tester.tap(find.text('White'));
    await tester.pump();

    expect(asked, 1);
    expect(repository.cast, isEmpty);
    expect(find.text('WHO WINS?'), findsOneWidget);
  });

  testWidgets('a pick is sent and the row turns to the server\'s split', (
    tester,
  ) async {
    final repository = _Repository(
      tallies: [const BoardVoteTally(gameId: _gameId, white: 3, black: 3)],
      answer: const BoardVoteTally(
        gameId: _gameId,
        white: 3,
        draw: 1,
        black: 4,
        mine: .black,
      ),
    );

    await _pump(tester, repository: repository);

    await tester.tap(find.text('Black'));
    await tester.pump();
    await tester.pump();

    expect(repository.cast, [(_tournamentId, _gameId, BoardVotePick.black)]);
    expect(find.text('CROWD · 8'), findsOneWidget);
    expect(
      find.text('W 38 · D 13 · B 50 — ✓ Black', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a pick the server refused puts the question back', (
    tester,
  ) async {
    final repository = _Repository(isCastRefused: true);

    await _pump(tester, repository: repository);

    await tester.tap(find.text('Draw'));
    await tester.pump();
    await tester.pump();

    expect(repository.cast, hasLength(1));
    expect(find.text('WHO WINS?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tally off the topic moves the counts and keeps the tick', (
    tester,
  ) async {
    final frames = StreamController<BoardVoteTally>();

    addTearDown(frames.close);

    await _pump(
      tester,
      frames: frames.stream,
      repository: _Repository(
        tallies: [
          const BoardVoteTally(gameId: _gameId, white: 1, mine: .white),
        ],
      ),
    );

    expect(find.text('CROWD · 1'), findsOneWidget);

    frames.add(const BoardVoteTally(gameId: _gameId, white: 1, black: 3));
    await tester.pump();
    await tester.pump();

    expect(find.text('CROWD · 4'), findsOneWidget);
    expect(
      find.text('W 25 · D 0 · B 75 — ✓ White', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a server without the votes endpoint shows no row at all', (
    tester,
  ) async {
    await _pump(tester, repository: _Repository(isReadBroken: true));
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('WHO WINS?'), findsNothing);
    expect(find.textContaining('CROWD'), findsNothing);
    expect(tester.getSize(find.byType(BoardVoteRow)).height, 0);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required _Repository repository,
  String? token = 'token',
  int viewerId = 99,
  Stream<BoardVoteTally>? frames,
  VoidCallback? onSignIn,
}) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sessionAccessTokenProvider.overrideWithValue(token),
        currentUserProvider.overrideWith(
          (ref) async =>
              token == null ? null : User(id: viewerId, nickname: 'viewer'),
        ),
        getBoardVotesUseCaseProvider.overrideWithValue(
          GetBoardVotesUseCase(repository: repository),
        ),
        castBoardVoteUseCaseProvider.overrideWithValue(
          CastBoardVoteUseCase(repository: repository),
        ),
        boardVoteCountsProvider(
          _tournamentId,
        ).overrideWith((ref) => frames ?? const Stream.empty()),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SizedBox(
                // The live board card's own width.
                width: 232,
                child: BoardVoteRow(
                  tournamentId: _tournamentId,
                  board: _board,
                  onSignIn: onSignIn ?? () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

class _Repository implements TournamentVotesRepository {
  _Repository({
    this.tallies = const [],
    this.answer,
    this.isReadBroken = false,
    this.isCastRefused = false,
  });

  final List<BoardVoteTally> tallies;
  final BoardVoteTally? answer;

  /// Fails on every read, not once: Riverpod retries a failed provider, and a
  /// one-shot failure would settle into the happy state.
  final bool isReadBroken;
  final bool isCastRefused;

  final List<(String, String, BoardVotePick)> cast = [];

  @override
  Future<List<BoardVoteTally>> getVotes(String tournamentId) async {
    if (isReadBroken) throw Exception('404');

    return tallies;
  }

  @override
  Future<BoardVoteTally> vote({
    required String tournamentId,
    required String gameId,
    required BoardVotePick pick,
  }) async {
    cast.add((tournamentId, gameId, pick));

    if (isCastRefused) throw Exception('409');

    return answer ?? BoardVoteTally(gameId: gameId, mine: pick);
  }
}
