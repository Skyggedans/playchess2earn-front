import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/profile_activity_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_activity_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';

/// Stubs only the repository boundary, so the real use case, the real provider
/// and the real unknown-kind filter all still run.
class _FakeActivityRepository implements ProfileActivityRepository {
  _FakeActivityRepository({this.rows = const [], this.failure});

  final List<ProfileActivity> rows;
  final Object? failure;

  @override
  Future<List<ProfileActivity>> getActivity({
    required int userId,
    DateTime? before,
    int? limit,
  }) async {
    if (failure != null) throw failure!;

    return rows;
  }

  @override
  Future<UserEarnings> getEarnings({required int userId}) async =>
      const UserEarnings(userId: 1, totalUsd: 0, currency: 'USD');
}

ProfileActivity _games({double? amountUsd, int games = 12, int wins = 8}) =>
    ProfileActivity(
      id: 'GAMES_PLAYED:2026-08-20:BULLET',
      kind: .gamesPlayed,
      at: DateTime(2026, 8, 20),
      amountUsd: amountUsd,
      ratingDelta: 17,
      counts: ProfileActivityCounts(
        games: games,
        wins: wins,
        draws: 0,
        losses: games - wins,
        speed: .bullet,
      ),
    );

Future<void> _pump(
  WidgetTester tester, {
  List<ProfileActivity> rows = const [],
  Object? failure,
  int? userId = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileActivityRepositoryProvider.overrideWith(
          (ref) => _FakeActivityRepository(rows: rows, failure: failure),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 360, child: ActivityCard(userId: userId)),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a day of play reads as one sentence with its record', (
    tester,
  ) async {
    await _pump(tester, rows: [_games(amountUsd: 12.5)]);

    expect(find.text('Played 12 Bullet games — 8W · 0D · 4L'), findsOneWidget);
    expect(find.text(r'+$12.50'), findsOneWidget);
  });

  // "1 Bullet games" is the kind of thing a reader notices, which is why there
  // are two keys rather than an ICU plural.
  testWidgets('a single game gets the singular sentence', (tester) async {
    await _pump(tester, rows: [_games(games: 1, wins: 1)]);

    expect(find.text('Played one Bullet game — 1W · 0D · 0L'), findsOneWidget);
  });

  testWidgets("a visitor's row shows no money column at all", (tester) async {
    await _pump(tester, rows: [_games()]);

    // Money absent, so the rating delta is what the row reports instead of a
    // misleading $0.00.
    expect(find.textContaining(r'$'), findsNothing);
    expect(find.text('+17'), findsOneWidget);
  });

  testWidgets('a reputation row reports the delta in rep, not in dollars', (
    tester,
  ) async {
    await _pump(
      tester,
      rows: [
        ProfileActivity(
          id: 'REPUTATION:4',
          kind: .reputation,
          at: DateTime(2026, 8, 19),
          reputationDelta: -5,
        ),
      ],
    );

    expect(find.text('Reputation changed'), findsOneWidget);
    expect(find.text('-5 rep'), findsOneWidget);
  });

  testWidgets('a tournament row names the tournament when the server did', (
    tester,
  ) async {
    await _pump(
      tester,
      rows: [
        ProfileActivity(
          id: 'TOURNAMENT_PRIZE:41',
          kind: .tournamentPrize,
          at: DateTime(2026, 8, 18),
          subjectName: 'Monthly of Prize',
        ),
      ],
    );

    expect(find.text('Placed in Monthly of Prize'), findsOneWidget);
  });

  testWidgets('an empty feed says so rather than drawing an empty card', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('a failed load says so rather than looking empty', (
    tester,
  ) async {
    await _pump(tester, failure: Exception('offline'));

    expect(find.text("Couldn't load the activity feed"), findsOneWidget);
  });

  testWidgets('a profile with no id never asks for a feed', (tester) async {
    await _pump(tester, userId: null);

    expect(find.text('Nothing here yet'), findsOneWidget);
  });
}
