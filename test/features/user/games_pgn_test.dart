import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

/// Records what the button asked the server for, and answers with [pgn].
class _RecordingRepository implements ProfileGamesRepository {
  @override
  Future<void> bookmark(String gameId) async {}

  @override
  Future<void> unbookmark(String gameId) async {}

  _RecordingRepository({
    this.pgn = '[Event "x"]\n\n1. e4 *\n',
    this.isBroken = false,
  });

  final String pgn;
  final bool isBroken;

  List<String>? exported;

  @override
  Future<List<ProfileGame>> getUserGames(int userId) async => const [];

  @override
  Future<String> exportPgn(List<String> gameIds) async {
    exported = gameIds;

    if (isBroken) throw Exception('boom');

    return pgn;
  }
}

/// The saved file, or nothing when the flow never got that far.
class _RecordingSaver {
  String? filename;
  String? text;
  String? mimeType;

  Future<void> call({
    required String filename,
    required String text,
    required String mimeType,
  }) async {
    this.filename = filename;
    this.text = text;
    this.mimeType = mimeType;
  }
}

/// [count] finished games, alternating win and loss, newest first.
///
/// Deliberately more than one page: the whole point of the button is that it
/// exports the history the table is showing, not the rows on screen.
List<ProfileGame> _games(int count) => List.generate(
  count,
  (i) => ProfileGame(
    id: 'g-$i',
    variant: i.isEven ? GameVariant.classic : GameVariant.crazyHouse,
    speed: GameSpeedClass.blitz,
    timeBase: 300000,
    timeIncrement: 0,
    opponentNickname: 'opp$i',
    opponentRating: 1300,
    side: GameSide.white,
    winnerSide: i.isEven ? GameSide.white : GameSide.black,
    ratingDelta: i.isEven ? 8 : -8,
    stake: 10,
    money: i.isEven ? 10 : -10,
    playedAt: DateTime(2026, 8, 20).subtract(Duration(days: i)),
  ),
);

/// [count] staked series, newest first, the first [longer] of them played
/// over two rounds and the rest over one — one history row per round, every
/// round under its game's id (EG-490).
List<ProfileGame> _series(int count, {int longer = 0}) => [
  for (final i in Iterable<int>.generate(count))
    for (final round in i < longer ? const [2, 1] : const [1])
      profileGameFixture(
        id: 's-$i',
        opponent: 'opp$i',
        playedAt: DateTime(
          2026,
          8,
          20,
        ).subtract(Duration(days: i)).add(Duration(minutes: round)),
        roundNumber: round,
        roundCount: i < longer ? 2 : 1,
      ),
];

Future<void> _pump(
  WidgetTester tester, {
  required _RecordingRepository repository,
  required _RecordingSaver saver,
  int count = 20,
  List<ProfileGame>? games,
  bool isOwn = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(1500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        profileGamesProvider(
          _userId,
        ).overrideWith((ref) => Future.value(games ?? _games(count))),
        profileGamesRepositoryProvider.overrideWith((ref) => repository),
        fileSaverProvider.overrideWith((ref) => saver.call),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GamesTab(
                user: profileUserFixture(),
                userId: _userId,
                isOwn: isOwn,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _tapDownload(WidgetTester tester) async {
  await tester.tap(find.text('⬇ Download PGN'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('somebody else\'s history offers no export at all', (
    tester,
  ) async {
    // The export is of the *caller's* games: the server skips every id that is
    // not theirs, so on another player's history this button could only ever
    // come back "nothing to export". A control that cannot succeed is not
    // offered.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver, isOwn: false);

    expect(find.text('⬇ Download PGN'), findsNothing);
  });

  testWidgets('the export is the whole history, not the visible page', (
    tester,
  ) async {
    // The table pages at eight rows. A button in the card's heading is a
    // promise about the card, and the card's body is the entire table.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);
    await _tapDownload(tester);

    expect(repository.exported, hasLength(20));
    expect(repository.exported, contains('g-19'));
  });

  testWidgets('a filtered table exports what it is filtering to', (
    tester,
  ) async {
    // Filtering to wins halves the list. Exporting the unfiltered history here
    // would be the failure nobody notices until they open the file.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);

    await tester.tap(find.text('Wins'));
    await tester.pumpAndSettle();

    await _tapDownload(tester);

    expect(repository.exported, hasLength(10));
    expect(
      repository.exported,
      everyElement(matches(RegExp(r'g-\d*[02468]$'))),
    );
  });

  testWidgets('the file is handed to the platform, named and typed', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);
    await _tapDownload(tester);

    expect(saver.text, contains('1. e4'));
    expect(saver.mimeType, 'application/x-chess-pgn');
    expect(saver.filename, startsWith('playchess2earn-winged004-'));
    expect(saver.filename, endsWith('.pgn'));
  });

  testWidgets('an export the server empties says which emptiness it was', (
    tester,
  ) async {
    // The server answers 200 with an empty body when nothing survives — every
    // requested game already gone, or no round with a move in it. A zero-byte
    // file would be a worse answer than a sentence.
    final repository = _RecordingRepository(pgn: '');
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);
    await _tapDownload(tester);

    expect(saver.filename, isNull);
    expect(
      find.text(
        'Nothing to export — none of these games has any moves recorded.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a filter that matches nothing says that, not something else', (
    tester,
  ) async {
    // The table is already saying "No games match these filters"; a snackbar
    // blaming missing moves would be answering a question nobody asked.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);

    // None of the generated games is a draw, so this filter empties the table.
    await tester.tap(find.text('Draws'));
    await tester.pumpAndSettle();

    await _tapDownload(tester);

    expect(repository.exported, isNull);
    expect(
      find.text('Nothing to export — no game matches these filters.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed export says so rather than failing silently', (
    tester,
  ) async {
    final repository = _RecordingRepository(isBroken: true);
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);
    await _tapDownload(tester);

    expect(saver.filename, isNull);
    expect(find.text("Couldn't build the PGN. Try again."), findsOneWidget);
  });

  testWidgets('a history past the server cap exports its head and says so', (
    tester,
  ) async {
    // 500 is the server's limit; sending 501 is a 400 and no file at all. The
    // slice taken is the front of the order the user chose, so it is the part
    // they were looking at — and the sentence names both numbers.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver, count: 520);
    await _tapDownload(tester);

    expect(repository.exported, hasLength(pgnExportLimit));
    expect(saver.filename, isNotNull);
    expect(
      find.textContaining('Exported the first 500 games of 520'),
      findsOneWidget,
    );
  });

  testWidgets('a series is exported once, under its game id', (tester) async {
    // Every round of a series is a row of its own, and every row carries the
    // game's id. The server exports all the rounds of each id it is sent, so
    // sending the id once per row would put the same match in the file twice.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(
      tester,
      repository: repository,
      saver: saver,
      games: _series(3, longer: 2),
    );
    await _tapDownload(tester);

    expect(repository.exported, ['s-0', 's-1', 's-2']);
  });

  testWidgets('each game is sent where it first appears in the table', (
    tester,
  ) async {
    // Sorted by result, round 1 of `z-s` (a win) comes before the draw `a-x`,
    // and round 2 of `z-s` (a loss) after it. The order sent is the table's,
    // by each game's first row — not the ids sorted, nor each game's last row.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(
      tester,
      repository: repository,
      saver: saver,
      games: [
        profileGameFixture(
          id: 'z-s',
          opponent: 'seriesOpp',
          playedAt: DateTime(2026, 8, 20, 10, 30),
          winnerSide: .black,
          roundNumber: 2,
          roundCount: 2,
        ),
        profileGameFixture(
          id: 'a-x',
          opponent: 'drawnOpp',
          playedAt: DateTime(2026, 8, 20, 10, 20),
          winnerSide: null,
        ),
        profileGameFixture(
          id: 'z-s',
          opponent: 'seriesOpp',
          playedAt: DateTime(2026, 8, 20, 10, 10),
          roundCount: 2,
        ),
      ],
    );

    await tester.tap(find.text('RESULT'));
    await tester.pumpAndSettle();

    await _tapDownload(tester);

    expect(repository.exported, ['z-s', 'a-x']);
  });

  testWidgets('the cap counts games, not the rounds in them', (tester) async {
    // 520 rows, but 260 games: well inside one export, so nothing is cut and
    // nothing says it was.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(
      tester,
      repository: repository,
      saver: saver,
      games: _series(260, longer: 260),
    );
    await _tapDownload(tester);

    expect(repository.exported, hasLength(260));
    expect(find.textContaining('Exported the first'), findsNothing);
    expect(saver.filename, isNotNull);
  });

  testWidgets('past the cap, the sentence counts games too', (tester) async {
    // 505 games over 515 rows: the head of the games is exported, and the
    // numbers named are games — the unit the cap is in.
    final repository = _RecordingRepository();
    final saver = _RecordingSaver();

    await _pump(
      tester,
      repository: repository,
      saver: saver,
      games: _series(505, longer: 10),
    );
    await _tapDownload(tester);

    // The head of the table's order, each game once.
    expect(repository.exported, [
      for (final i in Iterable<int>.generate(pgnExportLimit)) 's-$i',
    ]);
    expect(
      find.textContaining('Exported the first 500 games of 505'),
      findsOneWidget,
    );
  });
}
