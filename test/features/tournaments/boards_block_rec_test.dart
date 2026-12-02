import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/boards_block.dart';

import 'tournament_fixtures.dart';

final _board = TournamentBoard(
  gameId: 'game-1',
  boardNumber: 1,
  white: const TournamentBoardPlayer(
    userId: 1,
    nickname: 'white001',
    rating: 1500,
    points: 4,
  ),
  black: const TournamentBoardPlayer(
    userId: 2,
    nickname: 'black002',
    rating: 1480,
    points: 2,
  ),
  startedAt: fixtureNow,
  isFinished: false,
);

/// A board card carries the REC pill when the game is being recorded
/// (tour2-social.jsx). The board itself does not say so; under full recording
/// every game of the arena is, which is the one case the card can claim.
void main() {
  testWidgets('a recorded arena marks every board REC', (tester) async {
    await _pump(tester, isRecorded: true);

    final pill = find.text('REC');

    expect(pill, findsOneWidget);
    expect(tester.takeException(), isNull);

    // Drawn inside the card's own width, not off its edge.
    final card = tester.getRect(
      find.ancestor(of: pill, matching: find.byType(InkWell)).first,
    );

    expect(tester.getRect(pill).right, lessThanOrEqualTo(card.right));
  });

  testWidgets('an arena without full recording claims nothing', (tester) async {
    await _pump(tester, isRecorded: false);

    expect(find.text('REC'), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, {required bool isRecorded}) async {
  tester.view.physicalSize = const Size(1200, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sessionAccessTokenProvider.overrideWithValue(null),
        ...quietBoardVotes(),
        tournamentBoardsProvider.overrideWith((ref, id) async => [_board]),
        tournamentProvider.overrideWith2(
          (_) => _FakeTournament(
            tournamentFixture().copyWith(
              recordingMode: isRecorded ? .full : .optional,
            ),
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BoardsBlock(tournamentId: 'tourney000001'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

class _FakeTournament extends TournamentNotifier {
  _FakeTournament(this._tournament);

  final Tournament _tournament;

  @override
  Future<Tournament> build(String tournamentId) async => _tournament;
}
