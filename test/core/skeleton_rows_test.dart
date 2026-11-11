import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: darkTheme,
    home: Scaffold(body: SizedBox(width: 600, child: child)),
  ),
);

/// EG-733: a list that is still loading holds its place with the shape of
/// its rows, where a spinner in an empty box made the page jump when the rows
/// arrived. One widget for every list, so they all wait the same way.
void main() {
  testWidgets('draws as many rows as it is asked for, at the height given', (
    tester,
  ) async {
    await _pump(tester, const SkeletonRows(rowCount: 4, rowHeight: 52));

    expect(find.byKey(SkeletonRows.rowKey), findsNWidgets(4));
    expect(tester.getSize(find.byType(SkeletonRows)).height, 4 * 52);
  });

  testWidgets('is still: nothing keeps the page drawing frames', (
    tester,
  ) async {
    await _pump(tester, const SkeletonRows());
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a list without avatars is drawn without the round bone', (
    tester,
  ) async {
    await _pump(tester, const SkeletonRows(rowCount: 1, hasAvatar: false));

    expect(find.byKey(SkeletonRows.avatarKey), findsNothing);

    await _pump(tester, const SkeletonRows(rowCount: 1));

    expect(find.byKey(SkeletonRows.avatarKey), findsOneWidget);
  });
}
