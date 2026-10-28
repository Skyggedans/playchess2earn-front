import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

import '../../support/pump_at.dart';

UserPerformance _performance({
  int rating = 1263,
  int ratingDelta = 38,
  String? title,
  int? titleRating,
  String? nextTitle = 'CM',
  int? nextTitleRating = 1900,
  double net = 124.5,
}) => UserPerformance(
  userId: 7,
  period: PerformancePeriod.week,
  windowStart: DateTime.utc(2026, 8, 17),
  windowEnd: DateTime.utc(2026, 8, 24),
  net: net,
  previousNet: 105,
  netPct: 18,
  games: 42,
  wins: 26,
  losses: 14,
  draws: 2,
  ratingDelta: ratingDelta,
  rating: rating,
  title: title,
  titleRating: titleRating,
  nextTitle: nextTitle,
  nextTitleRating: nextTitleRating,
  currentWinStreak: 4,
  bestWinStreak: 7,
  biggestWin: 50,
  chart: const [],
);

Future<void> _pump(
  WidgetTester tester, {
  UserPerformance? performance,
  WatchPulse? pulse,
  double width = 1200,
}) => pumpAtWidth(
  tester,
  width,
  SingleChildScrollView(
    child: PerfScoreboard(performance: performance ?? _performance()),
  ),
  scope: (shell) => ProviderScope(
    overrides: [
      watchPulseProvider.overrideWith(
        (ref) => pulse == null
            ? const Stream<WatchPulse>.empty()
            : Stream.value(pulse),
      ),
    ],
    child: shell,
  ),
);

/// The fill fraction the progress bar actually renders.
double _fillFraction(WidgetTester tester) => tester
    .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
    .widthFactor!;

void main() {
  final perf = t.home.perf;

  testWidgets('shows the rating, its movement and the window profit', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('1263'), findsOneWidget);
    expect(find.text('▲ 38'), findsOneWidget);
    expect(find.textContaining('124.50'), findsOneWidget);
  });

  testWidgets('the shield watermark is gold, as the design has it', (
    tester,
  ) async {
    // `design/homepage.css:540` paints `.pb-shield` in `var(--gold)`,
    // which is `Palette.yellow`. Green is
    // the colour of the live dot and of the "all clear" word beside it in the
    // same card, so a green shield reads as a second status light.
    await _pump(tester);

    final shield = tester.widget<Icon>(find.byIcon(Icons.shield_outlined));

    expect(shield.color, Palette.yellow);
  });

  testWidgets('names the rung above and how far it is', (tester) async {
    await _pump(tester);

    expect(
      find.text(perf.toNextTitle(points: 637, title: 'CM', rating: 1900)),
      findsOneWidget,
    );
    expect(find.text(perf.unrated(rating: 1263)), findsOneWidget);
  });

  testWidgets('fills the bar across the band, not from zero', (tester) async {
    // 2150 sits a quarter of the way from the FM floor to the IM one. Measuring
    // from zero would have drawn it at 93% and called an FM nearly an IM.
    await _pump(
      tester,
      performance: _performance(
        rating: 2150,
        title: 'FM',
        titleRating: 2100,
        nextTitle: 'IM',
        nextTitleRating: 2300,
      ),
    );

    expect(_fillFraction(tester), closeTo(0.25, 0.001));
  });

  testWidgets('an unrated player fills from the bottom of the ladder', (
    tester,
  ) async {
    await _pump(tester);

    expect(_fillFraction(tester), closeTo(1263 / 1900, 0.001));
  });

  testWidgets('at the top of the ladder there is no bar to draw', (
    tester,
  ) async {
    await _pump(
      tester,
      performance: _performance(
        rating: 2600,
        title: 'GM',
        titleRating: 2500,
        nextTitle: null,
        nextTitleRating: null,
      ),
    );

    // Not a full bar held forever: there is nothing above GM to progress to.
    expect(find.byType(FractionallySizedBox), findsNothing);
    expect(find.text(perf.atTheTop), findsOneWidget);
  });

  testWidgets('reports how many games the detector checked today', (
    tester,
  ) async {
    await _pump(tester, pulse: const WatchPulse(verifiedToday: 12450));

    await tester.pump();

    expect(
      find.text(perf.verifiedToday(count: formatCompactCount(12450))),
      findsOneWidget,
    );
  });

  testWidgets('says it does not know rather than claiming zero checks', (
    tester,
  ) async {
    // The frame omits the count when the detector has nothing to say, and a
    // card announcing "0 games verified today" as a fact is worse than a dash.
    await _pump(tester);

    expect(find.text(perf.verifiedToday(count: unknownStat)), findsOneWidget);
  });

  testWidgets('two cards on a desktop, one on a tablet', (tester) async {
    await _pump(tester);

    final wide = tester.getSize(find.text(perf.antiCheatTitle));

    await _pump(tester, width: 900);

    // `.perfbar` collapses to one column at ≤980, so the card gets the whole
    // width rather than sharing it.
    expect(tester.getSize(find.text(perf.antiCheatTitle)).width, isNot(wide));
  });
}
