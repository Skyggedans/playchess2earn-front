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

Future<void> _pump(
  WidgetTester tester, {
  required _RecordingRepository repository,
  required _RecordingSaver saver,
  int count = 20,
}) async {
  await tester.binding.setSurfaceSize(const Size(1500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        profileGamesProvider(
          _userId,
        ).overrideWith((ref) => Future.value(_games(count))),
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
              child: GamesTab(user: profileUserFixture(), userId: _userId),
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

  testWidgets('an empty export says so and saves nothing', (tester) async {
    // The server answers 200 with an empty body when nothing survives — every
    // requested game gone, or no round with a move in it. A zero-byte file
    // would be a worse answer than a sentence.
    final repository = _RecordingRepository(pgn: '');
    final saver = _RecordingSaver();

    await _pump(tester, repository: repository, saver: saver);
    await _tapDownload(tester);

    expect(saver.filename, isNull);
    expect(
      find.text(
        'Nothing to export — no game in this view has any moves recorded.',
      ),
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
}
