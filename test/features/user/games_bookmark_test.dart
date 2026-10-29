import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

ProfileGame _game({
  required String id,
  bool isBookmarked = false,
  int daysAgo = 0,
}) => ProfileGame(
  id: id,
  variant: GameVariant.classic,
  speed: GameSpeedClass.blitz,
  timeBase: 300000,
  timeIncrement: 0,
  opponentNickname: 'opp',
  opponentRating: 1300,
  side: GameSide.white,
  winnerSide: GameSide.white,
  ratingDelta: 8,
  stake: 10,
  money: 10,
  playedAt: DateTime(2026, 8, 20).subtract(Duration(days: daysAgo)),
  isBookmarked: isBookmarked,
);

/// The history as the server holds it, so a mark written here is a mark the
/// next read comes back with — which is the only way to tell a star that
/// changed from one that merely redrew.
class _FakeGamesRepository implements ProfileGamesRepository {
  _FakeGamesRepository({required this.games, this.isRefusing = false});

  final List<ProfileGame> games;
  final bool isRefusing;
  final calls = <String>[];

  @override
  Future<List<ProfileGame>> getUserGames(int userId) async => games;

  @override
  Future<void> bookmark(String gameId) async {
    calls.add('bookmark:$gameId');

    if (isRefusing) throw Exception('refused');

    _set(gameId, isBookmarked: true);
  }

  @override
  Future<void> unbookmark(String gameId) async {
    calls.add('unbookmark:$gameId');

    if (isRefusing) throw Exception('refused');

    _set(gameId, isBookmarked: false);
  }

  void _set(String gameId, {required bool isBookmarked}) {
    final index = games.indexWhere((game) => game.id == gameId);

    games[index] = games[index].copyWith(isBookmarked: isBookmarked);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

Future<void> _pump(WidgetTester tester, _FakeGamesRepository repository) async {
  await tester.binding.setSurfaceSize(const Size(1500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileGamesRepositoryProvider.overrideWith((ref) => repository),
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
                isOwn: true,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  final t = AppLocale.en.buildSync().user.profile.games;

  /// The star was drawn from a field the mapper hardcoded false, so it could
  /// never appear and the filter beside it counted a structural zero (EG-655).
  testWidgets('the star must mark a game, and the mark must stick', (
    tester,
  ) async {
    final repository = _FakeGamesRepository(games: [_game(id: 'g-0')]);

    await _pump(tester, repository);

    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.gameBookmark('g-0')));
    await tester.pumpAndSettle();

    expect(repository.calls, ['bookmark:g-0']);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('tapping a marked game unmarks it', (tester) async {
    final repository = _FakeGamesRepository(
      games: [_game(id: 'g-0', isBookmarked: true)],
    );

    await _pump(tester, repository);

    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.gameBookmark('g-0')));
    await tester.pumpAndSettle();

    expect(repository.calls, ['unbookmark:g-0']);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
  });

  /// A write the server refused must not leave a star claiming otherwise.
  testWidgets('a refused mark leaves the star as it was', (tester) async {
    final repository = _FakeGamesRepository(
      games: [_game(id: 'g-0')],
      isRefusing: true,
    );

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.gameBookmark('g-0')));
    await tester.pumpAndSettle();

    expect(repository.calls, ['bookmark:g-0']);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
  });

  testWidgets('the Bookmarks filter counts and filters for real', (
    tester,
  ) async {
    final repository = _FakeGamesRepository(
      games: [
        _game(id: 'g-0', isBookmarked: true),
        _game(id: 'g-1', daysAgo: 1),
      ],
    );

    await _pump(tester, repository);

    await tester.tap(find.text(t.filterBookmarks));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.gameBookmark('g-0')), findsOneWidget);
    expect(find.byKey(E2eKeys.gameBookmark('g-1')), findsNothing);
  });
}
