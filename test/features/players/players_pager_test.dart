import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_pager.dart';

import '../../support/pump_at.dart';

/// The pager pages for real, so the design's cumulative "load more" chrome had
/// to be reinterpreted rather than copied. What it must never do is leave a
/// page unreachable.
void main() {
  Future<void> pumpPager(
    WidgetTester tester, {
    required int pageNumber,
    required int totalPages,
    int rowCount = 12,
    int totalElements = 240,
  }) => pumpAtWidth(
    tester,
    1200,
    PlayersPager(
      pageNumber: pageNumber,
      pageSize: 12,
      rowCount: rowCount,
      totalElements: totalElements,
      totalPages: totalPages,
      onPrev: () {},
      onNext: () {},
      onPage: (_) {},
    ),
    // The pager reads no width at all: the number is room to render in
    // rather than a device, so the scale would only move it.
    isScaled: false,
  );

  testWidgets('the summary counts from the page offset', (tester) async {
    await pumpPager(tester, pageNumber: 1, totalPages: 20);

    expect(find.text('Showing 13–24 of 240'), findsOneWidget);
  });

  testWidgets('a short board offers every page', (tester) async {
    await pumpPager(tester, pageNumber: 0, totalPages: 4, totalElements: 40);

    for (final page in ['1', '2', '3', '4']) {
      expect(find.text(page), findsOneWidget);
    }

    expect(find.text('…'), findsNothing);
  });

  testWidgets('a long board windows around where you are', (tester) async {
    await pumpPager(tester, pageNumber: 6, totalPages: 20);

    // First, last, and the neighbours of page 7 — so nothing is more than two
    // clicks away. The design's fixed 1..5 strip would strand pages 6 to 19.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('…'), findsNWidgets(2));
  });

  testWidgets('the first page has no gap in front of it', (tester) async {
    await pumpPager(tester, pageNumber: 0, totalPages: 20);

    expect(find.text('…'), findsOneWidget);
  });

  testWidgets('the last page cannot be advanced past', (tester) async {
    await pumpPager(tester, pageNumber: 19, totalPages: 20, rowCount: 5);

    final next = tester.widget<Opacity>(
      find
          .ancestor(of: find.text('Next page'), matching: find.byType(Opacity))
          .first,
    );

    expect(next.opacity, .4);
  });
}
