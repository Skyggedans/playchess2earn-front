import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';

import '../../support/pump_at.dart';

/// The waiting column read a build-time `DateTime.now()`, so between realtime
/// frames it froze — on a quiet lobby, for minutes at a time. `useNow` is what
/// the board reads instead.
///
/// What is pinned here is the rebuild, not the arithmetic: a widget test's fake
/// clock advances, the wall clock `DateTime.now()` reads does not, so asserting
/// that the rendered string changed would only be asserting how slowly the test
/// ran. Every pump carries an explicit duration — a ticking clock never
/// settles, so `pumpAndSettle` would spin until it timed out.
void main() {
  testWidgets('a second passing is a rebuild', (tester) async {
    final builds = <DateTime>[];

    await pumpAtWidth(tester, 400, _Ticking(builds: builds));

    expect(builds, hasLength(1));

    await tester.pump(const Duration(seconds: 1));

    expect(builds, hasLength(2));

    await tester.pump(const Duration(seconds: 1));

    expect(builds, hasLength(3));
  });

  testWidgets('a quiet second does not rebuild twice', (tester) async {
    final builds = <DateTime>[];

    await pumpAtWidth(tester, 400, _Ticking(builds: builds));

    await tester.pump(const Duration(milliseconds: 500));

    expect(builds, hasLength(1));

    await tester.pump(const Duration(milliseconds: 500));

    expect(builds, hasLength(2));
  });

  testWidgets('the clock stops when the widget goes away', (tester) async {
    final builds = <DateTime>[];

    await pumpAtWidth(tester, 400, _Ticking(builds: builds));
    await pumpAtWidth(tester, 400, const SizedBox.shrink());

    final after = builds.length;

    await tester.pump(const Duration(seconds: 3));

    expect(builds, hasLength(after));
  });

  test('a span is written the way the whole board writes one', () {
    expect(fmtWait(43), '43s');
    expect(fmtWait(523), '8m 43s');
    expect(fmtWait(3600 + 7 * 60), '1h 07m');
  });
}

/// Records every build the clock causes.
class _Ticking extends HookWidget {
  const _Ticking({required this.builds});

  final List<DateTime> builds;

  @override
  Widget build(BuildContext context) {
    final now = useNow();

    builds.add(now);

    return Text(fmtWait(builds.length));
  }
}
