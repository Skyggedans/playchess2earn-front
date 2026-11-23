import 'dart:async';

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
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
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

import '../features/players/players_fixtures.dart';
import 'bundled_fonts.dart';
import 'pump_at.dart';
import 'settings_fixture.dart';

/// The main screens with the site in a translated [language] (EG-808): the
/// strings are that language's, not English, and the lobby, the players page,
/// Settings → Game, the signed-in header and the game page lay out without an
/// overflow at a phone and a desktop width — longer wording (Indonesian) or
/// denser script (Chinese, Japanese) must fit where the English did.
void runTranslationsSmoke(AppLanguage language) {
  final locale = Locale(language.code);

  setUpAll(() async {
    await loadBundledFonts();

    documentLanguageWriter = (lang, {required isRtl}) {};

    await applyAppLanguage(language);
  });

  tearDownAll(() async {
    await applyAppLanguage(.en);

    documentLanguageWriter = writeDocumentLanguage;
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('${language.code} has its own strings, not the English fallback', () {
    final english = AppLocale.en.buildSync();

    expect(LocaleSettings.currentLocale.languageCode, language.code);
    expect(t.players.title, isNot(english.players.title));
    expect(t.common.cancel, isNot(english.common.cancel));
    expect(t.settings.game.title, isNot(english.settings.game.title));
  });

  for (final window in _windows) {
    final width = window.toInt();

    testWidgets('the lobby lays out in ${language.code} at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        locale,
        const HomePage(),
        scope: (shell) => ProviderScope(
          overrides: [currentUserProvider.overrideWith((ref) async => null)],
          child: shell,
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('the players page lays out in ${language.code} at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        locale,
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

      expect(tester.takeException(), isNull);
      expect(find.text(t.players.title), findsWidgets);
    });

    testWidgets('Settings → Game lays out in ${language.code} at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        locale,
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

      expect(tester.takeException(), isNull);
    });

    testWidgets('the signed-in header lays out in ${language.code} at $width', (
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
              locale: locale,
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

      expect(tester.takeException(), isNull);
    });

    testWidgets('the game page lays out in ${language.code} at $width', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        locale,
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

      expect(tester.takeException(), isNull);
    });
  }
}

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
  Locale locale,
  Widget page, {
  required Widget Function(Widget shell) scope,
  double height = 1400,
}) async {
  await pumpAtWidth(
    tester,
    window,
    page,
    height: height,
    locale: locale,
    scope: scope,
  );

  for (final _ in Iterable<int>.generate(6)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}
