import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

import '../../support/pump_at.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

UserPerformance _performance(PerformancePeriod period) => UserPerformance(
  userId: 7,
  period: period,
  windowStart: DateTime.utc(2026, 8, 17),
  windowEnd: DateTime.utc(2026, 8, 24),
  net: 18.5,
  previousNet: 10,
  netPct: 12,
  games: 6,
  wins: 4,
  losses: 2,
  draws: 0,
  ratingDelta: 11,
  rating: 1263,
  currentWinStreak: 2,
  bestWinStreak: 3,
  biggestWin: 25,
  chart: const [],
);

void main() {
  final stats = t.home.stats;

  testWidgets('a period is asked for by name, and the copy follows it', (
    tester,
  ) async {
    final asked = <PerformancePeriod>[];

    await pumpAtWidth(
      tester,
      1100,
      const SingleChildScrollView(child: StatsBlock()),
      scope: (shell) => ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => _viewer),
          userPerformanceProvider.overrideWith((ref, args) async {
            asked.add(args.$2);

            return _performance(args.$2);
          }),
        ],
        child: shell,
      ),
    );

    await tester.pump(const Duration(milliseconds: 50));

    expect(asked, [PerformancePeriod.week]);
    // The scoreboard's profit label carries the unit too.
    expect(find.textContaining(stats.unitWeek.toUpperCase()), findsNWidgets(2));

    await tester.tap(find.text(stats.periodDay));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // The window is the server's answer, not a client-side filter: a new
    // period is a new request.
    expect(asked, [PerformancePeriod.week, PerformancePeriod.day]);
    expect(find.textContaining(stats.unitDay.toUpperCase()), findsNWidgets(2));
    expect(find.textContaining('vs previous day'), findsOneWidget);
  });

  testWidgets('the segment labels come from the catalogue, not the source', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      1100,
      const SingleChildScrollView(child: StatsBlock()),
      scope: (shell) => ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) async => _viewer),
          userPerformanceProvider.overrideWith(
            (ref, args) async => _performance(args.$2),
          ),
        ],
        child: shell,
      ),
    );

    await tester.pump(const Duration(milliseconds: 50));

    // The block used to hold 'Day'/'Week'/'Month' and 'this week' as Dart
    // literals, which no translation could ever reach.
    for (final label in [
      stats.periodDay,
      stats.periodWeek,
      stats.periodMonth,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });
}
