import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/live_block.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/live_snapshot.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Stream<IList<GameState>> live,
  WatchPulse? pulse,
  VoidCallback? onRead,
}) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      // A failed feed is answered by the block's Try again, not by a retry
      // timer that would outlive the test.
      retry: (_, _) => null,
      overrides: [
        liveGamesProvider.overrideWith((ref) {
          onRead?.call();

          return live;
        }),
        watchPulseProvider.overrideWith(
          (ref) => pulse == null
              ? const Stream<WatchPulse>.empty()
              : Stream.value(pulse),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: SingleChildScrollView(child: LiveBlock())),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// The block only draws rows it can render, so a fixture needs an id and a
/// position.
GameState _game(String id) => GameState(
  id: id,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  receivedAt: DateTime(2026, 8, 23),
);

void main() {
  final live = t.home.live;

  testWidgets('a feed that has not answered yet is not reported as empty', (
    tester,
  ) async {
    // A stream that never emits: the provider has no value and no error.
    await _pump(tester, live: const Stream<IList<GameState>>.empty());

    // The block used to fall back to an empty list, so it announced "no live
    // games" — and counted zero of them — before the first frame arrived.
    expect(find.text(live.empty), findsNothing);
    expect(find.text(live.inProgress(count: 0)), findsNothing);

    expect(find.text(live.loading), findsOneWidget);

    // EG-772: the cards' own shape holds the place, not a spinner in a gap
    // the grid then pushes the stats down from.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(LiveBlock.skeletonCardKey), findsNWidgets(3));

    for (final card in find.byKey(LiveBlock.skeletonCardKey).evaluate()) {
      final size = card.size!;

      expect(size.width, greaterThan(100));
      expect(size.height, greaterThan(100));
    }
  });

  testWidgets('an answered but empty feed still says there are none', (
    tester,
  ) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    await tester.pump();

    expect(find.text(live.empty), findsOneWidget);
    // EG-826: "0 money games in progress" beside a line that already says
    // there are none read badly; the empty line speaks for both.
    expect(find.textContaining('in progress'), findsNothing);
    expect(find.text(live.loading), findsNothing);
  });

  testWidgets('one board reads in the singular, with no money pitch', (
    tester,
  ) async {
    await _pump(
      tester,
      live: Stream.value(IList([_game('g0')])),
      pulse: const WatchPulse(boards: 1),
    );

    await tester.pump();

    expect(find.text('1 game in progress'), findsOneWidget);
    expect(find.textContaining('money'), findsNothing);
  });

  testWidgets('a failed feed says so, and does not claim emptiness', (
    tester,
  ) async {
    await _pump(tester, live: Stream.error(Exception('no socket')));

    await tester.pump();

    expect(find.text(live.loadError), findsOneWidget);
    expect(find.text(live.empty), findsNothing);
    expect(find.text(live.loading), findsNothing);
    expect(find.byKey(LiveBlock.skeletonCardKey), findsNothing);
  });

  // EG-772: a failed feed was a dead end — a sentence and nothing to press.
  testWidgets('a failed feed offers Try again, which asks the feed again', (
    tester,
  ) async {
    var reads = 0;

    await _pump(
      tester,
      // Broadcast, so the second read can listen again.
      live: Stream<IList<GameState>>.error(
        Exception('no socket'),
      ).asBroadcastStream(),
      onRead: () => reads++,
    );

    await tester.pump();

    expect(reads, 1);

    await tester.tap(find.text(live.retry));
    await tester.pump(const Duration(milliseconds: 16));

    expect(reads, 2);
  });

  testWidgets('the headline counts every live board, not the six on screen', (
    tester,
  ) async {
    // The snapshot is capped at thirty, so counting it said "6 games in
    // progress" on a platform running three hundred.
    await _pump(
      tester,
      live: Stream.value(IList([for (var i = 0; i < 6; i++) _game('g$i')])),
      pulse: const WatchPulse(boards: 312),
    );

    await tester.pump();

    expect(find.text(live.inProgress(count: 312)), findsOneWidget);
    expect(find.text('312 games in progress'), findsOneWidget);
  });

  testWidgets('without the pulse it falls back to what it can see', (
    tester,
  ) async {
    // Never larger than the truth, which is the point: a snapshot length is a
    // floor on the total, and a wrong-but-low number beats an invented one.
    await _pump(
      tester,
      live: Stream.value(IList([for (var i = 0; i < 4; i++) _game('g$i')])),
    );

    await tester.pump();

    expect(find.text(live.inProgress(count: 4)), findsOneWidget);
  });

  testWidgets('a snapshot at its cap is counted as a floor, not a total', (
    tester,
  ) async {
    // The feed carries the top thirty boards and no more. Printing "30 money
    // games in progress" while the pulse is in flight states the cap as the
    // total, and a busy platform spends that second claiming to be quiet.
    await _pump(
      tester,
      live: Stream.value(
        IList([for (var i = 0; i < liveSnapshotCap; i++) _game('g$i')]),
      ),
    );

    await tester.pump();

    expect(
      find.text(live.inProgressAtLeast(count: liveSnapshotCap)),
      findsOneWidget,
    );
    expect(find.text(live.inProgress(count: liveSnapshotCap)), findsNothing);
  });

  testWidgets('the pulse still outranks the floor once it lands', (
    tester,
  ) async {
    await _pump(
      tester,
      live: Stream.value(
        IList([for (var i = 0; i < liveSnapshotCap; i++) _game('g$i')]),
      ),
      pulse: const WatchPulse(boards: 312),
    );

    await tester.pump();

    expect(find.text(live.inProgress(count: 312)), findsOneWidget);
    expect(find.text('312 games in progress'), findsOneWidget);
    expect(
      find.text(live.inProgressAtLeast(count: liveSnapshotCap)),
      findsNothing,
    );
  });

  testWidgets('the way out to the hub is offered', (tester) async {
    await _pump(tester, live: Stream.value(const IListConst([])));

    await tester.pump();

    expect(find.text(live.openWatch), findsOneWidget);
  });
}
