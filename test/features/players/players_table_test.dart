import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/sortable_header_label.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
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

  /// Three coloured segments with no legend are a decoration, not a figure.
  testWidgets('the form bar must name what its segments are', (tester) async {
    await pumpTable(tester, rows: [player(wins: 700, draws: 184, losses: 400)]);

    final tooltips = tester
        .widgetList<Tooltip>(find.byType(Tooltip))
        .map((tip) => tip.message)
        .toList();

    expect(tooltips, contains('700 W · 184 D · 400 L'));
  });

  /// A single letter in a coloured square says nothing about which game it
  /// was, and the column header does not say either.
  testWidgets('each streak chip must name its result', (tester) async {
    await pumpTable(
      tester,
      rows: [
        player(streak: const ['W', 'D', 'L']),
      ],
    );

    final tooltips = tester
        .widgetList<Tooltip>(find.byType(Tooltip))
        .map((tip) => tip.message)
        .toList();

    expect(tooltips, containsAll(<String>['Won', 'Drew', 'Lost']));
  });

  /// The row already tracks hover and spent it only on the follow heart, so
  /// the mockup's lifted background and gold left edge never appeared.
  testWidgets('a hovered row must take a background and a gold edge', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player()]);

    final row = find.byType(FollowHeartButton);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);

    await tester.sendEventToBinding(pointer.hover(tester.getCenter(row)));
    await tester.pumpAndSettle();

    final decorations = tester
        .widgetList<Container>(find.byType(Container))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>();

    final lifted = decorations
        .where((box) => box.color == Palette.navy3)
        .toList();

    expect(lifted, isNotEmpty, reason: 'the hovered row lifts its background');
    expect(
      // The start edge: the left one here, the right one in Arabic (EG-804).
      (lifted.first.border! as BorderDirectional).start.color,
      Palette.yellow,
      reason: 'and carries the gold edge down its leading side',
    );
  });

  /// The rating column already says the number; a pill beside the name
  /// repeating it is the same figure twice in one row (EG-791).
  testWidgets('a row must show its rating once, in the rating column', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player()]);

    expect(find.text('2140'), findsOneWidget);
  });

  /// The percentage and the W/D/L chips already say the record; a third
  /// encoding as a proportion bar only adds height (EG-791).
  testWidgets('the form cell must carry no proportion bar', (tester) async {
    await pumpTable(tester, rows: [player()]);

    final bars = tester
        .widgetList<ColoredBox>(find.byType(ColoredBox))
        .where(
          (box) => <Color>[
            Palette.green,
            Palette.blue,
            Palette.red,
          ].contains(box.color),
        );

    expect(bars, isEmpty);
  });

  testWidgets('a single game must read "1 game", not "1 games"', (
    tester,
  ) async {
    await pumpTable(tester, rows: [player(games: 1)]);

    expect(find.textContaining('1 game'), findsOneWidget);
    expect(find.textContaining('1 games'), findsNothing);
  });

  /// The viewer's own row had an empty Play cell, which read as a layout
  /// fault rather than "this is you" (EG-791).
  testWidgets('the viewer\'s own row must say "You" where Challenge would be', (
    tester,
  ) async {
    container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, email: 'me@test', nickname: 'me'),
        ),
      ],
    );
    addTearDown(container.dispose);

    await pumpTable(tester, rows: [player()]);
    await tester.pump();

    expect(find.text('You'), findsOneWidget);
    expect(find.text('Challenge'), findsNothing);
  });
}
