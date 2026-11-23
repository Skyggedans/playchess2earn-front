import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

import '../../support/bundled_fonts.dart';

Game _game(int index) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: DateTime.utc(2026, 8, 23, 11),
  position: index + 1,
);

Lobby _lobby({int rowCount = 4}) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: List.generate(rowCount, _game).lock,
    number: 0,
    totalPages: rowCount == 0 ? 0 : 1,
    totalElements: rowCount,
  ),
);

class _StaticRepository implements LobbyRepository {
  _StaticRepository(this._lobby);

  final Lobby _lobby;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => _lobby;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The lobby card's live strip (EG-802): "● N online · K playing · M in lobby"
/// under the title, from the same counts as the players header, with the
/// online count a way into the players board's Online filter.
void main() {
  setUpAll(loadBundledFonts);

  const stats = PlayersStats(
    total: 29,
    online: 2,
    gamesPlaying: 3,
    lobbyOpen: 4,
  );

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    double width = 1440,
    Lobby? lobby,
    PlayersStats playersStats = stats,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    final page = lobby ?? _lobby();
    final container = ProviderContainer(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => _StaticRepository(page)),
        lobbyProvider.overrideWith((ref) => Stream.value(page)),
        currentUserProvider.overrideWith((ref) async => null),
        playersStatsProvider.overrideWith((ref) async => playersStats),
      ],
    );

    addTearDown(container.dispose);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: LobbyBoard(balance: 100, onAddFunds: (_) {}),
            ),
          ),
        ),
        GoRoute(
          path: '/players',
          builder: (_, _) => const Scaffold(body: Text('the players board')),
        ),
      ],
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: MaterialApp.router(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            builder: (context, shell) => GlobalUiScale(child: shell!),
            routerConfig: router,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    // The board builds the header once the lobby is in; the counts it asks
    // for then answer on the frame after.
    await tester.pump(const Duration(milliseconds: 16));

    return container;
  }

  void expectWhole(WidgetTester tester, String text, double width) {
    final finder = find.text(text);

    expect(finder, findsOneWidget, reason: text);
    expect(tester.getRect(finder).right, lessThanOrEqualTo(width));
    expect(
      tester.renderObject<RenderParagraph>(finder).didExceedMaxLines,
      isFalse,
      reason: '$text is cut off',
    );
  }

  testWidgets('the lobby header must carry online, playing and in lobby', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('2 online'), findsOneWidget);
    expect(find.text('3 games playing'), findsOneWidget);
    expect(find.text('4 in lobby'), findsOneWidget);
    // The total belongs to the players page; the lobby says who is here now.
    expect(find.textContaining('29 players'), findsNothing);
  });

  testWidgets('an empty lobby must carry the strip too', (tester) async {
    await pump(tester, lobby: _lobby(rowCount: 0));

    expect(find.text('2 online'), findsOneWidget);
    expect(find.text('3 games playing'), findsOneWidget);
  });

  testWidgets(
    'the empty lobby must count the same players online as the strip, the viewer left out',
    (tester) async {
      await pump(
        tester,
        lobby: _lobby(rowCount: 0),
        playersStats: const PlayersStats(
          total: 29,
          online: 1,
          gamesPlaying: 0,
          lobbyOpen: 0,
        ),
      );

      expect(find.text('1 online'), findsOneWidget);
      expect(find.text('1 PLAYER ONLINE RIGHT NOW'), findsOneWidget);
    },
  );

  testWidgets('counts an older server does not send must not be shown', (
    tester,
  ) async {
    await pump(tester, playersStats: const PlayersStats(total: 29, online: 2));

    expect(find.text('2 online'), findsOneWidget);
    expect(find.textContaining('playing'), findsNothing);
    expect(find.textContaining('in lobby'), findsNothing);
  });

  testWidgets(
    'tapping the online count must open the players board on the Online filter',
    (tester) async {
      final container = await pump(tester);

      await tester.tap(find.text('2 online'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('the players board'), findsOneWidget);
      expect(
        container.read(playersFilterSelectionProvider).status,
        PlayerStatusFilter.online,
      );
    },
  );

  for (final width in [390.0, 320.0, 1140.0, 1440.0]) {
    testWidgets('at $width the strip must be whole and on its own line', (
      tester,
    ) async {
      await pump(
        tester,
        width: width,
        playersStats: const PlayersStats(
          total: 1308096,
          online: 308096,
          gamesPlaying: 12045,
          lobbyOpen: 3021,
        ),
      );

      expect(tester.takeException(), isNull);

      for (final text in [
        '308,096 online',
        '12,045 games playing',
        '3,021 in lobby',
      ]) {
        expectWhole(tester, text, width);
      }

      // Under the title, never squeezed into its row: the title and the
      // games-waiting count keep their line, and the sort keeps its place.
      final title = tester.getRect(find.text('Lobby').first);
      final strip = tester.getRect(find.text('308,096 online'));

      expect(strip.top, greaterThanOrEqualTo(title.bottom));

      if (width >= 1140) {
        expectWhole(tester, '4 games waiting for you', width);
      }
    });
  }
}
