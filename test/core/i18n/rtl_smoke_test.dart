import 'dart:async';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/integration/pages.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/players/players_fixtures.dart';
import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import '../../support/settings_fixture.dart';

/// The main screens with the site in Arabic (EG-804): written right to left,
/// laid out without an overflow at a phone and a desktop width — and the
/// chess board itself NOT mirrored, because a1 is a1 in every language.
///
/// The Arabic strings are not in this tree yet; the screens read English in a
/// right-to-left layout, which is exactly the case a missing translation
/// falls back to, and what the layout has to survive.
const _ar = Locale('ar');

const _windows = [390.0, 1440.0];

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => _player;
}

class _StubGameStateFeed extends GameStateFeed {
  @override
  Stream<GameState> build(String gameId) => Stream.value(
    GameState(
      id: 'g1',
      receivedAt: DateTime.now(),
      timersUpdatedAt: DateTime.now(),
      ownSide: .white,
      currentSide: .white,
      whitePlayerNickname: 'you',
      blackPlayerNickname: 'qwerty56',
      whitePlayerTime: const Duration(minutes: 5),
      blackPlayerTime: const Duration(minutes: 5),
      status: .inProgress,
      isSpectator: false,
      fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      lobbyGame: Game.defaults().copyWith(
        timeLimit: .limited,
        recordable: false,
        bet: Money.fromNum(10, isoCode: 'USDT'),
      ),
    ),
  );
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

class _StubPlayers implements PlayersRepository {
  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async => Players(
    page: domain.Page(
      totalPages: 1,
      totalElements: 2,
      content: IList([
        player(id: 1, nickname: 'zugzwang_zoe'),
        player(id: 2, nickname: 'rook_lift'),
      ]),
      number: 0,
      sorting: null,
    ),
  );

  @override
  Future<PlayersStats> getStats() async =>
      const PlayersStats(total: 1308096, online: 308096);

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: IList([earner()]));
}

Future<void> _pump(
  WidgetTester tester,
  double window,
  Widget page, {
  required Widget Function(Widget shell) scope,
  double height = 1400,
}) async {
  await pumpAtWidth(
    tester,
    window,
    page,
    height: height,
    locale: _ar,
    scope: scope,
  );

  for (final _ in Iterable<int>.generate(6)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void _expectRightToLeft(WidgetTester tester, Finder page) {
  expect(tester.takeException(), isNull);
  expect(Directionality.of(tester.element(page)), TextDirection.rtl);
}

void main() {
  setUpAll(loadBundledFonts);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Arabic is one of the locales the app is built with', () {
    expect(AppLanguage.supportedLocales, contains(_ar));
  });

  for (final window in _windows) {
    final width = window.toInt();

    testWidgets('the lobby reads right to left at $width', (tester) async {
      await _pump(
        tester,
        window,
        const HomePage(),
        scope: (shell) => ProviderScope(
          overrides: [currentUserProvider.overrideWith((ref) async => null)],
          child: shell,
        ),
      );

      _expectRightToLeft(tester, find.byType(HomePage));
    });

    testWidgets('the players page reads right to left at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        const PlayersPage(),
        height: 3000,
        scope: (shell) => ProviderScope(
          overrides: [
            playersRepositoryProvider.overrideWithValue(_StubPlayers()),
            currentUserProvider.overrideWith((ref) async => null),
          ],
          child: shell,
        ),
      );

      _expectRightToLeft(tester, find.byType(PlayersPage));
    });

    testWidgets('Settings → Game reads right to left at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        const SingleChildScrollView(child: GameSection()),
        scope: (shell) => ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) async => _player),
            settingsRepositoryProvider.overrideWithValue(
              StubSettingsRepository(),
            ),
          ],
          child: shell,
        ),
      );

      _expectRightToLeft(tester, find.byType(GameSection));
    });

    testWidgets('the signed-in header reads right to left at $width', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const MainScaffold(child: SizedBox.shrink()),
          ),
        ],
      );

      addTearDown(router.dispose);

      tester.view.physicalSize = Size(window, 900);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            routerProvider.overrideWithValue(router),
            currentUserProvider.overrideWith((ref) async => _player),
            authControllerProvider.overrideWith(_SignedIn.new),
            walletBalanceProvider.overrideWith(
              (ref) async => const WalletBalance(
                availableUsd: 1250.5,
                pendingUsd: 0,
                escrowUsd: 25,
                escrowStakeCount: 1,
                currency: 'USD',
              ),
            ),
            isRealMoneyAllowedProvider.overrideWithValue(true),
            unreadNotificationsCountProvider.overrideWith((ref) async => 2),
            unreadMessagesCountProvider.overrideWith((ref) async => 1),
            runningGamesProvider.overrideWith(
              (ref) => Stream.value(const <GameState>[].lock),
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp.router(
              theme: darkTheme,
              locale: _ar,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLanguage.supportedLocales,
              builder: (context, shell) => GlobalUiScale(child: shell),
              routerConfig: router,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      _expectRightToLeft(tester, find.byType(MainScaffold));
    });

    testWidgets('the game page reads right to left at $width', (tester) async {
      await _pump(
        tester,
        window,
        const GamePage(gameId: 'g1'),
        height: 1000,
        scope: (shell) => ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) async => null),
            gameStateFeedProvider('g1').overrideWith(_StubGameStateFeed.new),
            gamePresenceFeedProvider('g1').overrideWith(
              (ref) => Stream.value(const GamePresence(gameId: 'g1')),
            ),
            spectatorsFeedProvider('g1').overrideWith(_StubSpectatorsFeed.new),
          ],
          child: shell,
        ),
      );

      _expectRightToLeft(tester, find.byType(GamePage));

      // Drawn the right way round: a mirroring transform would put the
      // board's left edge right of its right one.
      final board = find.byType(cg.Chessboard);

      expect(
        tester.getTopLeft(board).dx,
        lessThan(tester.getBottomRight(board).dx),
      );
    });
  }

  testWidgets('the board is not mirrored: a1 is bottom left and e2e4 is '
      'played from where e2 and e4 are drawn', (tester) async {
    // chessground paints the squares, the pieces and the coordinates on a
    // canvas, in absolute offsets, so no Directionality reaches them — this
    // pins it, by playing a move at the left-to-right squares under Arabic.
    final moves = <String>[];

    await pumpAtWidth(
      tester,
      800,
      Center(
        child: SizedBox.square(
          dimension: 360,
          child: RawBoard(
            gameState: GameState(
              receivedAt: DateTime(2026),
              id: 'g1',
              status: .inProgress,
              ownSide: .white,
              currentSide: .white,
              fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
              legalMoves: {
                'e2': {'e3', 'e4'}.lock,
              }.lock,
            ),
            onMove: (from, to, uci, {promotion}) => moves.add(uci),
          ),
        ),
      ),
      locale: _ar,
      isScaled: false,
      scope: (shell) => ProviderScope(
        overrides: [currentUserProvider.overrideWith((ref) async => null)],
        child: shell,
      ),
    );

    expect(
      Directionality.of(tester.element(find.byType(RawBoard))),
      TextDirection.rtl,
    );

    final chessboard = find.byType(cg.Chessboard);
    final squareSize = tester.widget<cg.Chessboard>(chessboard).squareSize;
    final topLeft = tester.getTopLeft(chessboard);

    Offset centre(dc.Square square) =>
        topLeft +
        Offset(
          (square.file + 0.5) * squareSize,
          (7 - square.rank + 0.5) * squareSize,
        );

    await tester.tapAt(centre(dc.Square.e2));
    await tester.pump();
    await tester.tapAt(centre(dc.Square.e4));
    await tester.pump();

    expect(moves, ['e2e4']);
  });
}
