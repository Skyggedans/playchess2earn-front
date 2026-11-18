import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart'
    hide TournamentPage;
import 'package:playchess2earn/src/features/tournaments/presentation/pages/tournament_page.dart';

import '../../support/pump_at.dart';

/// A tournament page waits in its own shape and fails with a way out: the
/// centred spinner gave way to a page-sized jump, and the failure was a muted
/// line with nothing to press but the browser's reload.
void main() {
  testWidgets('waits on a skeleton of the page, not a spinner', (tester) async {
    await _pump(tester, () => _Pending());

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(SkeletonRows), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page that failed to load offers Try again, which reads it '
      'again', (tester) async {
    _Failing.builds = 0;

    await _pump(tester, () => _Failing());
    await tester.pumpAndSettle();

    final retry = find.text('Try again');

    expect(retry, findsOneWidget);

    final before = _Failing.builds;

    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(_Failing.builds, greaterThan(before));
    expect(find.text('Try again'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  TournamentNotifier Function() notifier,
) => pumpAtWidth(
  tester,
  390,
  const TournamentPage(tournamentId: 'tourney000001'),
  height: 1600,
  scope: (shell) => ProviderScope(
    // A failed load is answered by the page, not by Riverpod's retry timer.
    retry: (_, _) => null,
    overrides: [
      currentUserProvider.overrideWith((ref) async => null),
      tournamentProvider.overrideWith2((_) => notifier()),
    ],
    child: shell,
  ),
);

class _Pending extends TournamentNotifier {
  @override
  Future<Tournament> build(String tournamentId) =>
      Completer<Tournament>().future;
}

/// Fails every time, so Riverpod's own retry cannot settle it into data.
class _Failing extends TournamentNotifier {
  static int builds = 0;

  @override
  Future<Tournament> build(String tournamentId) async {
    builds++;

    throw Exception('down');
  }
}
