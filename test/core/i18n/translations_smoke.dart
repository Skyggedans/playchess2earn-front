import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/integration/pages.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/players/players_fixtures.dart';
import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import '../../support/settings_fixture.dart';

/// The main screens with the site in a translated [language] (EG-808): the
/// lobby, the players page and Settings → Game, at a phone and a desktop
/// width, read in that language and lay out without an overflow — the longer
/// Spanish, Portuguese and French strings have to fit where the English ones
/// did.
///
/// [playersTitle] and [gameSettingsTitle] are the language's own words for
/// the two titles, so a file that failed to load — and fell back to English —
/// fails here rather than passing on English strings.
void translationsSmoke(
  AppLanguage language, {
  required String playersTitle,
  required String gameSettingsTitle,
}) {
  const windows = [390.0, 1440.0];
  const player = User(id: 1, email: 'me@test', nickname: 'winged004');

  Future<void> pump(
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
      locale: language.locale,
      scope: scope,
    );

    for (final _ in Iterable<int>.generate(6)) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  setUpAll(() async {
    await loadBundledFonts();
    await applyAppLanguage(language);
  });

  tearDownAll(() => applyAppLanguage(.en));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('${language.nativeName} has its own translation in the tree', () {
    expect(LocaleSettings.currentLocale.languageCode, language.code);
  });

  for (final window in windows) {
    final width = window.toInt();

    testWidgets('the lobby fits in ${language.code} at $width', (tester) async {
      await pump(
        tester,
        window,
        const HomePage(),
        scope: (shell) => ProviderScope(
          overrides: [currentUserProvider.overrideWith((ref) async => null)],
          child: shell,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('the players page fits in ${language.code} at $width', (
      tester,
    ) async {
      await pump(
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

      expect(tester.takeException(), isNull);
      expect(find.text(playersTitle), findsWidgets);
    });

    testWidgets('Settings → Game fits in ${language.code} at $width', (
      tester,
    ) async {
      await pump(
        tester,
        window,
        const SingleChildScrollView(child: GameSection()),
        scope: (shell) => ProviderScope(
          overrides: [
            currentUserProvider.overrideWith((ref) async => player),
            settingsRepositoryProvider.overrideWithValue(
              StubSettingsRepository(),
            ),
          ],
          child: shell,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text(gameSettingsTitle), findsWidgets);
    });
  }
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
  Future<PlayersStats> getStats() async => const PlayersStats(
    total: 1308096,
    online: 308096,
    gamesPlaying: 41250,
    lobbyOpen: 1830,
  );

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: IList([earner()]));
}
