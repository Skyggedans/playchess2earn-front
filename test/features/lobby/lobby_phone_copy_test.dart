import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import '../../support/whole_words.dart';

/// The lobby on a phone, signed out (EG-826): a header line that is read, not
/// cut to "live games update in real ti…", and an empty list that invites a
/// game rather than promising money.
Lobby _page(List<Game> games) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: games.lock,
    number: 0,
    totalPages: 1,
    totalElements: games.length,
  ),
);

class _Repository implements LobbyRepository {
  _Repository(this._rows);

  final Lobby _rows;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => owner == null ? _rows : _page(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<void> _pump(
  WidgetTester tester,
  double width, {
  List<Game> games = const [],
  Locale? locale,
}) async {
  final rows = _page(games);

  await pumpAtWidth(
    tester,
    width,
    // Inside the page's own gutters, as the home page lays it out: the full
    // window width is room the board never has.
    SingleChildScrollView(
      child: PageContent(
        child: LobbyBoard(
          balance: 100,
          onAddFunds: (_) {},
          onCreateGame: () {},
        ),
      ),
    ),
    locale: locale,
    scope: (shell) => ProviderScope(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => _Repository(rows)),
        playersStatsProvider.overrideWith(
          (ref) async => const PlayersStats(
            total: 29,
            online: 0,
            gamesPlaying: 0,
            lobbyOpen: 0,
          ),
        ),
        lobbyProvider.overrideWith((ref) => Stream.value(rows)),
        lobbyUpdatesProvider.overrideWith((ref) => const Stream.empty()),
        sessionAccessTokenProvider.overrideWithValue(null),
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: shell,
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadBundledFonts);

  final board = t.lobby.board;

  group('the empty lobby', () {
    testWidgets('says there are no open games, without a money pitch', (
      tester,
    ) async {
      await _pump(tester, 390);

      expect(find.text('No open games right now'), findsOneWidget);
      expect(find.text(board.noGamesHint), findsOneWidget);
      expect(board.noGames.toLowerCase().contains('money'), isFalse);
      expect(board.noGamesHint.toLowerCase().contains('money'), isFalse);
    });
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('at $width the header line is whole, not cut short', (
      tester,
    ) async {
      await _pump(tester, width);

      expect(tester.takeException(), isNull);

      final line = find.text(board.liveUpdates);

      expect(line, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(line).didExceedMaxLines,
        isFalse,
        reason: 'the header line is cut to an ellipsis',
      );
      expectWholeWords(tester, line);
    });

    testWidgets('at $width the games-waiting count is whole', (tester) async {
      await _pump(
        tester,
        width,
        games: [
          Game.defaults().copyWith(
            id: 'g1',
            creatorNickname: 'desktop-player',
            bet: Money.fromNum(10, isoCode: 'USDT'),
            createdAt: DateTime.utc(2026, 11, 24, 10),
            position: 1,
          ),
        ],
      );

      expect(tester.takeException(), isNull);

      final line = find.text(board.gamesWaiting(count: 1));

      expect(line, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(line).didExceedMaxLines,
        isFalse,
      );
    });
  }

  testWidgets('right to left at 390 the header still fits', (tester) async {
    await _pump(tester, 390, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
  });
}
