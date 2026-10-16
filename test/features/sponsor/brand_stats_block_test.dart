import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_stats_block.dart';

const _stats = SponsorStats(
  addedToPrizePools: 24500,
  tournamentsSponsored: 12,
  playersReached: 8420,
  biggestPrizePool: 5000,
);

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  bool isBig = true,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: BrandStatsBlock(stats: _stats, isBig: isBig),
        ),
      ),
    ),
  );
}

/// Where the tile holding [label] starts. The tile, not the label: a tile's
/// number can be scaled down to fit, which moves the label inside it.
Offset _cell(WidgetTester tester, String label) => tester.getTopLeft(
  find.ancestor(of: find.text(label), matching: find.byType(SurfaceCard)),
);

double _fontSize(WidgetTester tester, String value) =>
    tester.widget<Text>(find.text(value)).style!.fontSize!;

void main() {
  testWidgets('the big layout is one row of four from tablet width up', (
    tester,
  ) async {
    await _pump(tester, width: 1400);

    final tops = {
      for (final label in [
        'ADDED TO PRIZE POOLS',
        'TOURNAMENTS SPONSORED',
        'PLAYERS REACHED',
        'BIGGEST PRIZE FUND',
      ])
        _cell(tester, label).dy,
    };

    expect(tops, hasLength(1));
  });

  testWidgets('the big layout is two by two under 600 px', (tester) async {
    await _pump(tester, width: 500);

    expect(
      _cell(tester, 'ADDED TO PRIZE POOLS').dy,
      _cell(tester, 'TOURNAMENTS SPONSORED').dy,
    );
    expect(
      _cell(tester, 'PLAYERS REACHED').dy,
      _cell(tester, 'BIGGEST PRIZE FUND').dy,
    );
    expect(
      _cell(tester, 'PLAYERS REACHED').dy,
      greaterThan(_cell(tester, 'ADDED TO PRIZE POOLS').dy),
    );
  });

  testWidgets('the big layout sets the numbers larger than the small one', (
    tester,
  ) async {
    await _pump(tester, width: 1400, isBig: false);

    final small = _fontSize(tester, '12');

    await _pump(tester, width: 1400);

    expect(_fontSize(tester, '12'), greaterThanOrEqualTo(small + 12));
  });
}
