import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/pump_at.dart';

/// What the board says when the filters match nobody.
///
/// `EmptyState.line` cannot render an icon — its constructor nulls one out — so
/// the whole point of this test is that the empty state is the `.compact` form
/// and the design's magnifier is actually on screen.
void main() {
  testWidgets('the empty state keeps the header, the icon and both lines', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      1440,
      const PlayersTable(
        players: [],
        startRank: 1,
        emptyState: EmptyState(
          icon: Icons.search,
          title: 'No players match these filters',
          subtitle: 'Try widening the rating range or clearing a filter.',
        ),
      ),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
      // What is asserted is that the header survives an empty page, not what
      // a device of this width gets: room to render in, not a device.
      isScaled: false,
    );

    // The columns you are about to widen a filter for stay on screen.
    expect(find.text('PLAYER'), findsOneWidget);
    expect(find.text('TOTAL WON'), findsOneWidget);

    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('No players match these filters'), findsOneWidget);
    expect(
      find.text('Try widening the rating range or clearing a filter.'),
      findsOneWidget,
    );
  });

  testWidgets('EmptyState.line could not have served this', (tester) async {
    // The reason the board does not use it, asserted rather than remembered.
    await pumpAtWidth(
      tester,
      400,
      const EmptyState.line('No players match these filters'),
      // The line form's own composition, at room enough to render it.
      isScaled: false,
    );

    expect(find.byIcon(Icons.search), findsNothing);
  });
}
