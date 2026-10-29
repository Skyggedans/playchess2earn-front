import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/sortable_header_label.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/follow_heart_button.dart';

import '../../support/pump_at.dart';
import 'players_fixtures.dart';

/// The wide table: its columns, which of them sort, and the Watch action that
/// took over the design's row click.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
    );
    addTearDown(container.dispose);
  });

  Future<void> pumpTable(
    WidgetTester tester, {
    required List<Player> rows,
  }) async {
    await pumpAtWidth(
      tester,
      1440,
      PlayersTable(
        players: rows,
        startRank: 1,
        emptyState: const Text('nobody'),
      ),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
      // The table decides by its own box — `_formCutoffWidth`, which is the
      // columns' arithmetic and not a rung — so this width is the room it is
      // handed, never a device. The narrow case goes through `pumpAtArea`.
      isScaled: false,
    );
  }

  testWidgets('the header carries all six columns', (tester) async {
    await pumpTable(tester, rows: [player()]);

    expect(find.text('#'), findsOneWidget);
    expect(find.text('PLAYER'), findsOneWidget);
    expect(find.text('RATING'), findsOneWidget);
    expect(find.text('RECENT FORM'), findsOneWidget);
    expect(find.text('TOTAL WON'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });

  testWidgets('only rating and total won are sortable', (tester) async {
    await pumpTable(tester, rows: [player()]);

    final sortable = tester
        .widgetList<SortableHeaderLabel<PlayersSort>>(
          find.byType(SortableHeaderLabel<PlayersSort>),
        )
        .map((widget) => widget.field)
        .toList();

    expect(sortable, [PlayersSort.rating, PlayersSort.earned]);
  });

  testWidgets('tapping a header sorts by it, and again flips it', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player()]);

    // The board opens on Total won, so Rating is the "new column" case.
    await tester.tap(find.text('RATING'));
    await tester.pump();

    expect(container.read(playersSortSelectionProvider), (
      key: PlayersSort.rating,
      isAscending: false,
    ));

    await tester.tap(find.text('RATING'));
    await tester.pump();

    expect(container.read(playersSortSelectionProvider), (
      key: PlayersSort.rating,
      isAscending: true,
    ));
  });

  testWidgets('with a category picked the rating column says which', (
    tester,
  ) async {
    container
        .read(playersCategorySelectionProvider.notifier)
        .select(PlayerCategory.blitz);

    await pumpTable(tester, rows: [player()]);

    expect(find.text('BLITZ RATING'), findsOneWidget);
    expect(find.text('RATING'), findsNothing);
  });

  testWidgets('the money cell shows the total and the average stake', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player(earned: 184500, avgStake: 100)]);

    expect(find.text('184,500'), findsOneWidget);
    expect(find.textContaining('avg stake'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('a player who never staked shows no average line', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player(avgStake: null)]);

    expect(find.textContaining('avg stake'), findsNothing);
  });

  testWidgets('a player at a board can be watched', (tester) async {
    await pumpTable(
      tester,
      rows: [player(presence: .playing, currentGameId: 'g1')],
    );

    expect(find.byTooltip('Watch'), findsOneWidget);
  });

  testWidgets('a player who is merely online cannot', (tester) async {
    await pumpTable(tester, rows: [player(presence: .online)]);

    expect(find.byTooltip('Watch'), findsNothing);
  });

  testWidgets('a playing row with no board carries no Watch either', (
    tester,
  ) async {
    // Presence says playing but the id never arrived; a button that opens
    // nothing is worse than no button.
    await pumpTable(tester, rows: [player(presence: .playing)]);

    expect(find.byTooltip('Watch'), findsNothing);
  });

  testWidgets('a narrow table drops Recent form first, as the design does', (
    tester,
  ) async {
    await pumpAtArea(
      tester,
      800,
      PlayersTable(
        players: [player()],
        startRank: 1,
        emptyState: const Text('nobody'),
      ),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );

    expect(find.text('RECENT FORM'), findsNothing);
    expect(find.text('TOTAL WON'), findsOneWidget);
  });

  testWidgets('a touch device can reach the follow heart in a row', (
    tester,
  ) async {
    // The table is the wide layout, but wide is not the same as hovered: on a
    // tablet nothing ever enters the row, so a hover-only reveal left the heart
    // behind an IgnorePointer and following unreachable from the board — the
    // nickname link to the profile was the only way through (EG-127).
    await pumpTable(tester, rows: [player()]);

    final gate = tester.widget<IgnorePointer>(
      find
          .descendant(
            of: find.byType(FollowHeartButton),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );

    expect(gate.ignoring, isFalse);
  });

  testWidgets('an empty page still shows its header', (tester) async {
    await pumpTable(tester, rows: []);

    expect(find.text('TOTAL WON'), findsOneWidget);
    expect(find.text('nobody'), findsOneWidget);
  });
}
