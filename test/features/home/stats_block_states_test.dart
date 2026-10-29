import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

import '../../support/pump_at.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

UserPerformance _performance({
  int games = 42,
  int wins = 26,
  int losses = 14,
  int draws = 2,
  double net = 124.5,
  int? netPct = 18,
  double? biggestWin = 50,
  int currentWinStreak = 4,
  int bestWinStreak = 7,
  PerformancePeriod period = PerformancePeriod.week,
}) => UserPerformance(
  userId: 7,
  period: period,
  windowStart: DateTime.utc(2026, 8, 17),
  windowEnd: DateTime.utc(2026, 8, 24),
  net: net,
  previousNet: 105,
  netPct: netPct,
  games: games,
  wins: wins,
  losses: losses,
  draws: draws,
  ratingDelta: 38,
  rating: 1263,
  currentWinStreak: currentWinStreak,
  bestWinStreak: bestWinStreak,
  biggestWin: biggestWin,
  chart: [
    PerformanceBucket(startAt: DateTime.utc(2026, 8, 17), net: 22),
    PerformanceBucket(startAt: DateTime.utc(2026, 8, 18), net: -14),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  required Future<UserPerformance> Function() answer,
  User? viewer = _viewer,
  double width = 1100,
}) async {
  await pumpAtWidth(
    tester,
    width,
    const SingleChildScrollView(child: StatsBlock()),
    scope: (shell) => ProviderScope(
      // The app retries a failed build (main.dart), so an error otherwise
      // spends a while as a spinner. These are about what the block shows once
      // it HAS settled.
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => viewer),
        userPerformanceProvider.overrideWith((ref, args) => answer()),
      ],
      child: shell,
    ),
  );

  // The session resolves first and the panel asks only then, so the block needs
  // a second frame — never pumpAndSettle: the loading state never settles.
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  final stats = t.home.stats;

  testWidgets('says nothing at all to a signed-out visitor', (tester) async {
    // This is one person's money. There is no anonymous version of it.
    await _pump(tester, viewer: null, answer: () async => _performance());

    expect(find.text(stats.heading), findsNothing);
  });

  testWidgets('shows the block, not a zero, while it is still loading', (
    tester,
  ) async {
    await _pump(tester, answer: () => Completer<UserPerformance>().future);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('0'), findsNothing);
  });

  testWidgets('says the load failed, and offers a way out', (tester) async {
    await _pump(tester, answer: () async => throw Exception('boom'));

    expect(find.text(stats.loadError), findsOneWidget);
    expect(find.text(stats.retry), findsOneWidget);
  });

  group('the heading row', () {
    // `.stats-head` is a flex row that turns into a column at 680
    // (`design/homepage.css:705`). Ours was a `Wrap`, which breaks when its
    // children stop fitting — so the period picker dropped below the title at
    // whatever width the translated heading happened to need, and that width
    // is different in every locale.
    testWidgets('keeps the picker beside the title above 680', (tester) async {
      await _pump(tester, answer: () async => _performance(), width: 1000);

      final heading = tester.getRect(find.text(stats.heading));
      final picker = tester.getRect(find.text(stats.periodWeek));

      expect(picker.left, greaterThan(heading.right));
    });

    testWidgets('drops it under the title below 680', (tester) async {
      // `_headColumnBelow` is the mockup's 680 over the zoom, so a window of
      // 680 lands exactly on it.
      await _pump(tester, answer: () async => _performance(), width: 680);

      final heading = tester.getRect(find.text(stats.heading));
      final picker = tester.getRect(find.text(stats.periodWeek));

      expect(picker.top, greaterThan(heading.bottom));
      expect(picker.left, lessThan(heading.right));
    });
  });

  testWidgets('every bar in the chart says its own figure', (tester) async {
    // `design/home-stats.jsx:43` puts the value in a hover title on each
    // bucket. Without it the exact number is unreadable: the bars are drawn
    // against the window's own maximum, so their heights are a shape, not a
    // quantity, and a screen reader is told nothing at all.
    final handle = tester.ensureSemantics();

    await _pump(tester, answer: () async => _performance());

    expect(find.byTooltip('+22'), findsOneWidget);
    expect(find.byTooltip('−14'), findsOneWidget);

    expect(find.bySemanticsLabel(RegExp(r'\+22')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('−14')), findsOneWidget);

    handle.dispose();
  });

  testWidgets('an empty window says so instead of reporting zeros', (
    tester,
  ) async {
    await _pump(
      tester,
      answer: () async => _performance(games: 0, wins: 0, losses: 0, draws: 0),
    );

    expect(find.text(stats.emptyTitle(unit: stats.unitWeek)), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('renders the net, the record, the streak and the biggest win', (
    tester,
  ) async {
    await _pump(tester, answer: () async => _performance());

    // Twice on purpose: the scoreboard repeats the window's profit beside the
    // rating, exactly as `.pb-stats` does in the mockup.
    expect(find.textContaining('124.50'), findsNWidgets(2));
    expect(find.text(stats.vsPreviousWeek(pct: 18)), findsNothing);
    expect(find.textContaining('18% vs previous week'), findsOneWidget);
    expect(find.textContaining('26W'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text(stats.streakValue(count: 4)), findsOneWidget);
    expect(
      find.text(
        stats.bestStreak(
          unit: stats.unitWeek,
          streak: stats.streakValue(count: 7),
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('50'), findsOneWidget);
  });

  testWidgets('a window with nothing won shows a dash, never a zero payout', (
    tester,
  ) async {
    await _pump(tester, answer: () async => _performance(biggestWin: null));

    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('an unmeasurable change is named, not rendered as 0%', (
    tester,
  ) async {
    await _pump(tester, answer: () async => _performance(netPct: null));

    expect(find.text(stats.noComparison), findsOneWidget);
    expect(find.textContaining('vs previous'), findsNothing);
  });
}
