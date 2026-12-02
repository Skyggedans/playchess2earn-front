import 'dart:async';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/boards_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/pairing_banner_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/eligibility_nav_pill.dart';

import 'tournament_fixtures.dart';

/// The three surfaces this round rebuilt: the way in, the way to your board,
/// and what the grid does before it has one.
void main() {
  const id = 'tourney000001';

  group('the entry pill', () {
    testWidgets('answers the question in one word before it is opened', (
      tester,
    ) async {
      await _pump(
        tester,
        EligibilityNavPill(
          eligibility: _eligibility(isEligible: false, remaining: 2),
          recordingMode: TournamentRecordingMode.off,
          isBusy: false,
          onJoin: () {},
        ),
      );

      expect(find.text('Who can play'), findsOneWidget);
      expect(find.text('2 to go'), findsOneWidget);
    });

    testWidgets('says so once the viewer is in', (tester) async {
      await _pump(
        tester,
        EligibilityNavPill(
          eligibility: _eligibility(isJoined: true),
          recordingMode: TournamentRecordingMode.off,
          isBusy: false,
          onJoin: () {},
        ),
      );

      expect(find.text('registered'), findsOneWidget);
    });

    testWidgets('opens under itself, not over what is beside it', (
      tester,
    ) async {
      // The pill sits at the right end of the section nav, with the chat
      // column starting where it ends.
      await _pump(
        tester,
        Align(
          alignment: .topCenter,
          child: EligibilityNavPill(
            eligibility: _eligibility(isJoined: true),
            recordingMode: TournamentRecordingMode.off,
            isBusy: false,
            onJoin: () {},
          ),
        ),
      );

      await tester.tap(find.byType(EligibilityNavPill));
      await tester.pump();

      final pill = tester.getRect(find.byType(EligibilityNavPill));
      final card = tester.getRect(find.byType(DropdownCard));

      expect(card.right, moreOrLessEquals(pill.right, epsilon: 1));
      expect(card.top, greaterThanOrEqualTo(pill.bottom));
    });

    testWidgets('opened, repeats the answer and tells a registered viewer '
        'they are in', (tester) async {
      await _pump(
        tester,
        Align(
          alignment: .topCenter,
          child: EligibilityNavPill(
            eligibility: _eligibility(isJoined: true),
            recordingMode: TournamentRecordingMode.off,
            isBusy: false,
            onJoin: () {},
          ),
        ),
      );

      await tester.tap(find.byType(EligibilityNavPill));
      await tester.pump();

      // Once on the collapsed pill, once beside the card's title.
      expect(find.text('registered'), findsNWidgets(2));
      expect(
        find.text("You're registered and eligible for prizes"),
        findsOneWidget,
      );
    });
  });

  group('the pairing banner', () {
    testWidgets('finds your board without waiting for an event', (
      tester,
    ) async {
      // The reload case. The pairing frame is sent once and never replayed, so
      // reading it alone left somebody with a game open looking at "stand by".
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tournamentBoardByUserProvider(id).overrideWithValue({7: _board()}),
          ],
          child: _app(
            PairingBannerBlock(tournament: tournamentFixture(), userId: 7),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Your game is ready'), findsOneWidget);
    });

    testWidgets('and goes back to waiting when the board is gone', (
      tester,
    ) async {
      // `/boards` returns only unfinished boards, so the banner clears itself
      // when the game ends — nothing has to remember to take it down.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tournamentBoardByUserProvider(
              id,
            ).overrideWithValue(const <int, TournamentBoard>{}),
          ],
          child: _app(
            PairingBannerBlock(tournament: tournamentFixture(), userId: 7),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Your game is ready'), findsNothing);
    });
  });

  group('the boards grid', () {
    testWidgets('holds its place while loading instead of vanishing', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tournamentBoardsProvider(
              id,
            ).overrideWith((ref) => Completer<List<TournamentBoard>>().future),
          ],
          // Scrolled, as on the page: a live card is taller than this view.
          child: _app(
            const SingleChildScrollView(
              child: BoardsBlock(
                tournamentId: id,
                status: TournamentStatus.running,
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Boards in play'), findsOneWidget);
    });

    testWidgets('says the boards are catching up rather than nothing at all', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tournamentBoardsProvider(id).overrideWith(
              (ref) => Future<List<TournamentBoard>>.error('down'),
            ),
          ],
          // Scrolled, as on the page: a live card is taller than this view.
          child: _app(
            const SingleChildScrollView(
              child: BoardsBlock(
                tournamentId: id,
                status: TournamentStatus.running,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('The boards are catching up.'), findsOneWidget);
    });

    testWidgets('shows how many people are on a board', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionAccessTokenProvider.overrideWithValue(null),
            ...quietBoardVotes(),
            tournamentBoardsProvider(
              id,
            ).overrideWith((ref) async => [_board(watchers: 214)]),
          ],
          // Scrolled, as on the page: a live card is taller than this view.
          child: _app(
            const SingleChildScrollView(
              child: BoardsBlock(
                tournamentId: id,
                status: TournamentStatus.running,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('214 watching'), findsOneWidget);
    });

    testWidgets('a crazyhouse board shows each hand at its own edge', (
      tester,
    ) async {
      // After 1.e4 d5 2.exd5 Qxd5 each side holds a pawn; the grid shows
      // white at the bottom, so black's hand goes above the board.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionAccessTokenProvider.overrideWithValue(null),
            ...quietBoardVotes(),
            tournamentBoardsProvider(id).overrideWith(
              (ref) async => [
                _board(
                  fen:
                      'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
                ),
              ],
            ),
          ],
          // Scrolled, as on the page: a live card is taller than this view.
          child: _app(
            const SingleChildScrollView(
              child: BoardsBlock(
                tournamentId: id,
                status: TournamentStatus.running,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final board = tester.getRect(find.byType(RawBoard));

      expect(
        tester.getRect(find.byKey(E2eKeys.pocketSlot('black', 'pawn'))).bottom,
        lessThanOrEqualTo(board.top),
      );
      expect(
        tester.getRect(find.byKey(E2eKeys.pocketSlot('white', 'pawn'))).top,
        greaterThanOrEqualTo(board.bottom),
      );
    });

    testWidgets('a board is seen from white whoever is to move', (
      tester,
    ) async {
      // Black is named above the board, so black's pieces start there — the
      // board used to turn to whichever side was to move.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionAccessTokenProvider.overrideWithValue(null),
            ...quietBoardVotes(),
            tournamentBoardsProvider(id).overrideWith(
              (ref) async => [
                _board(
                  fen:
                      'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
                ),
              ],
            ),
          ],
          // Scrolled, as on the page: a live card is taller than this view.
          child: _app(
            const SingleChildScrollView(
              child: BoardsBlock(
                tournamentId: id,
                status: TournamentStatus.running,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        tester.widget<cg.Chessboard>(find.byType(cg.Chessboard)).orientation,
        dc.Side.white,
      );
    });
  });
}

/// Only the shell is factored out. The scope is built at each call site because
/// `Override` is not exported by the riverpod facade, so a shared helper cannot
/// name the type of the list it would take.
Widget _app(Widget child) => TranslationProvider(
  child: MaterialApp(
    theme: darkTheme,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: AppLocaleUtils.supportedLocales,
    home: Scaffold(body: child),
  ),
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(ProviderScope(child: _app(child)));
  await tester.pump();
}

TournamentEligibility _eligibility({
  bool isJoined = false,
  bool isEligible = true,
  int remaining = 0,
}) => TournamentEligibility(
  isEligible: isEligible,
  isJoined: isJoined,
  isLateJoinOpen: true,
  isFull: false,
  requirements: List.generate(
    remaining,
    (index) => const TournamentRequirement(
      key: TournamentRequirementKey.minReputation,
      isMet: false,
    ),
  ),
);

TournamentBoard _board({int watchers = 0, String? fen}) => TournamentBoard(
  gameId: 'game000000001',
  boardNumber: 3,
  white: const TournamentBoardPlayer(
    userId: 7,
    nickname: 'winged004',
    rating: 1467,
    points: 6,
  ),
  black: const TournamentBoardPlayer(
    userId: 9,
    nickname: 'kiliwen',
    rating: 1263,
    points: 4,
  ),
  startedAt: fixtureNow,
  isFinished: false,
  watchers: watchers,
  fen: fen,
);
