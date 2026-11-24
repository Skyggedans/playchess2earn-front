import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:playchess2earn/src/features/watch/application/providers.dart';
import 'package:playchess2earn/src/features/watch/application/tournaments_adapter.dart';
import 'package:playchess2earn/src/features/watch/application/watch_tweaks_controller.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';
import 'package:playchess2earn/src/features/watch/presentation/pages/watch_page.dart';

/// A fixed layout, so a test does not depend on what is on the device.
class _StubTweaks extends WatchTweaksController {
  _StubTweaks(this._tweaks);

  final WatchTweaks _tweaks;

  @override
  WatchTweaks build() => _tweaks;
}

/// The spectators' room without a socket behind it.
class _StubChatController extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) =>
      Stream.value(const IListConst<ChatMessage>([]));
}

GameState _board(String id, {required int stake}) => GameState(
  id: id,
  receivedAt: DateTime(2026, 8, 23),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: 'kingslayer_x',
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(stake, isoCode: 'USDT'),
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required Stream<IList<GameState>> live,
  WatchPulse? pulse,
  List<GameState> seeded = const [],
  List<GameState>? serverFiltered,
  WatchTweaks tweaks = const WatchTweaks(),
}) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope per pump: one test lays the hub out twice, and a second
      // pump into the same scope would keep the first one's overrides.
      key: UniqueKey(),
      // The app retries failed builds; a failing feed here must stay failed.
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        liveGamesProvider.overrideWith((ref) => live),
        watchPulseProvider.overrideWith(
          (ref) => pulse == null ? const Stream.empty() : Stream.value(pulse),
        ),
        // The hub composes three other features; none of them should reach the
        // network from a page test.
        nextTournamentsProvider.overrideWith(
          (ref) => Future.value(const <TournamentCard>[]),
        ),
        watchHighlightsProvider.overrideWith(
          (ref) => Future.value(const WatchHighlights()),
        ),
        chatControllerProvider.overrideWith2((_) => _StubChatController()),
        for (final game in seeded)
          liveGameStateProvider(
            game.id!,
          ).overrideWith((ref) => Stream.value(game)),
        if (serverFiltered != null)
          watchLiveGamesProvider.overrideWith(
            (ref, query) => Future.value(serverFiltered),
          ),
        watchTweaksControllerProvider.overrideWith(() => _StubTweaks(tweaks)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          // The hub renders inside the app shell, which supplies the Material.
          home: const Scaffold(body: WatchPage()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('with no live games settled, the hub shows the quiet state', (
    tester,
  ) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    expect(find.textContaining('Quiet hours'), findsOneWidget);
    // The masthead still renders, saying there are none (EG-826: not "0").
    expect(find.text('No live games right now'), findsOneWidget);
  });

  testWidgets('the masthead reports the platform, not the snapshot', (
    tester,
  ) async {
    await _pump(
      tester,
      live: Stream.value(const IListConst<GameState>([])),
      pulse: const WatchPulse(boards: 1284, watching: 8400),
    );

    // The snapshot is capped at thirty boards and carries no watchers, so both
    // of these can only come from the pulse frame.
    expect(find.textContaining('1284 live boards'), findsOneWidget);
    expect(find.textContaining('8.4k watching'), findsOneWidget);
  });

  testWidgets('with no pulse yet, the hub counts what it can see and says '
      'nothing about watchers', (tester) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    expect(find.textContaining('watching'), findsNothing);
  });

  testWidgets('with barely anything live, the schedule takes the lead — and '
      'the boards that are live still render', (tester) async {
    final boards = [_board('g1', stake: 50), _board('g2', stake: 10)];

    await _pump(tester, live: Stream.value(IList(boards)), seeded: boards);

    expect(find.text('Quiet hours — 2 boards live'), findsOneWidget);
    // Both boards are in the grid: the quiet panel replaces the featured
    // board, not the grid under it.
    expect(find.text('Live →'), findsNWidgets(2));
  });

  testWidgets('turning the featured board off puts it back in the grid', (
    tester,
  ) async {
    final boards = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    await _pump(
      tester,
      live: Stream.value(IList(boards)),
      seeded: boards,
      tweaks: const WatchTweaks(hasFeatured: false),
    );

    expect(find.text('Featured board · live'.toUpperCase()), findsNothing);
    // All three are cards now, not two and a hero.
    expect(find.text('Live →'), findsNWidgets(3));
  });

  testWidgets('turning the rail off leaves the page one column', (
    tester,
  ) async {
    final boards = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    await _pump(
      tester,
      live: Stream.value(IList(boards)),
      seeded: boards,
      tweaks: const WatchTweaks(hasRail: false),
    );

    expect(find.text('Biggest pots today'), findsNothing);
    expect(find.text('Biggest winnings today'), findsNothing);
  });

  testWidgets('narrowing the filters asks the server, not the snapshot', (
    tester,
  ) async {
    final onHand = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    // A board the snapshot never carried: it is past the broadcast's cap, and
    // only a server-side filter can reach it.
    final beyondTheCap = _board('g9', stake: 400);

    await _pump(
      tester,
      live: Stream.value(IList(onHand)),
      seeded: [...onHand, beyondTheCap],
      serverFiltered: [beyondTheCap],
      pulse: const WatchPulse(boards: 1284, watching: 8400),
    );

    await tester.tap(find.text('Atomic'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Showing 1 of 1284 boards'), findsOneWidget);
    // One card, and it is the one only the server could find.
    expect(find.text('Live →'), findsOneWidget);
  });

  testWidgets('once enough boards are live, one of them leads', (tester) async {
    final boards = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    await _pump(tester, live: Stream.value(IList(boards)), seeded: boards);

    expect(find.textContaining('Quiet hours'), findsNothing);
    expect(find.text('Featured board · live'.toUpperCase()), findsOneWidget);
    // The featured board is the biggest pool, and is not repeated in the grid.
    expect(find.text('Live →'), findsNWidgets(2));
  });

  group('the saved layout tweaks', () {
    final boards = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    testWidgets('the feed density lays the boards out as fewer, wider cards '
        'than the grid', (tester) async {
      await _pump(
        tester,
        live: Stream.value(IList(boards)),
        seeded: boards,
        tweaks: const WatchTweaks(hasFeatured: false, hasRail: false),
      );

      final gridWidth = tester.getSize(find.byType(LiveGameCard).first).width;

      // The grid card says its pool the short way; only the feed card spells
      // the prize out.
      expect(find.text('${t.home.live.win} '), findsNothing);

      await _pump(
        tester,
        live: Stream.value(IList(boards)),
        seeded: boards,
        tweaks: const WatchTweaks(
          density: .feed,
          hasFeatured: false,
          hasRail: false,
        ),
      );

      final feedWidth = tester.getSize(find.byType(LiveGameCard).first).width;

      expect(find.text('${t.home.live.win} '), findsNWidgets(3));
      expect(feedWidth, greaterThan(gridWidth * 1.3));
    });

    testWidgets('the chosen accent reaches the cards in the grid', (
      tester,
    ) async {
      await _pump(
        tester,
        live: Stream.value(IList(boards)),
        seeded: boards,
        tweaks: const WatchTweaks(hasFeatured: false, accent: .green),
      );

      // The biggest board's pool: 100 a side.
      final pool = tester.widget<Text>(
        find.descendant(
          of: find.byType(LiveGameCard),
          matching: find.text('200'),
        ),
      );

      expect(pool.style?.color, WatchAccent.green.color);
    });
  });

  group('a feed that fails', () {
    testWidgets('says so and offers a retry instead of announcing quiet '
        'hours', (tester) async {
      await _pump(tester, live: Stream.error(Exception('socket down')));

      expect(find.textContaining('Quiet hours'), findsNothing);
      expect(find.text(t.watch.error.title), findsOneWidget);
      expect(find.text(t.watch.error.retry), findsOneWidget);
    });

    testWidgets('the retry asks for the feed again', (tester) async {
      final boards = [
        _board('g1', stake: 100),
        _board('g2', stake: 50),
        _board('g3', stake: 10),
      ];

      var attempts = 0;

      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            currentUserProvider.overrideWith((ref) => Future.value(null)),
            liveGamesProvider.overrideWith((ref) {
              attempts++;

              return attempts == 1
                  ? Stream.error(Exception('socket down'))
                  : Stream.value(IList(boards));
            }),
            watchPulseProvider.overrideWith((ref) => const Stream.empty()),
            nextTournamentsProvider.overrideWith(
              (ref) => Future.value(const <TournamentCard>[]),
            ),
            watchHighlightsProvider.overrideWith(
              (ref) => Future.value(const WatchHighlights()),
            ),
            chatControllerProvider.overrideWith2((_) => _StubChatController()),
            for (final game in boards)
              liveGameStateProvider(
                game.id!,
              ).overrideWith((ref) => Stream.value(game)),
            watchTweaksControllerProvider.overrideWith(
              () => _StubTweaks(const WatchTweaks()),
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              home: const Scaffold(body: WatchPage()),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text(t.watch.error.retry));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.text(t.watch.error.title), findsNothing);
      expect(find.text('Live →'), findsNWidgets(2));
    });
  });

  group('the filter row', () {
    final boards = [
      _board('g1', stake: 100),
      _board('g2', stake: 50),
      _board('g3', stake: 10),
    ];

    testWidgets('every variant chip carries its mark, the way the lobby row '
        'does', (tester) async {
      await _pump(tester, live: Stream.value(IList(boards)), seeded: boards);

      final variants = t.game.gameVariant;

      for (final label in [
        variants.classic,
        variants.crazyHouse,
        variants.chess960,
        variants.kingOfTheHill,
        variants.atomic,
      ]) {
        final chip = find.ancestor(
          of: find.text(label),
          matching: find.byType(AppFilterChip),
        );

        final icon = find.descendant(
          of: chip,
          matching: find.byType(GameVariantIcon),
        );

        expect(icon, findsOneWidget, reason: label);
        expect(tester.getSize(icon).width, greaterThan(10), reason: label);
      }

      // "All" is not a variant, and wears the grid glyph instead.
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('All'),
            matching: find.byType(AppFilterChip),
          ),
          matching: find.byIcon(Icons.grid_view_rounded),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the chosen pool and rating segments wear the chosen accent', (
      tester,
    ) async {
      await _pump(
        tester,
        live: Stream.value(IList(boards)),
        seeded: boards,
        tweaks: const WatchTweaks(accent: .pink),
      );

      // "Any" is selected on both segments by default.
      final selected = tester.widgetList<Text>(find.text('Any'));

      expect(selected, hasLength(2));

      for (final label in selected) {
        expect(label.style?.color, WatchAccent.pink.color);
      }

      // An unselected option stays dim, whatever the accent.
      expect(
        tester.widget<Text>(find.text('1300+')).style?.color,
        isNot(WatchAccent.pink.color),
      );
    });
  });

  group('an empty grid', () {
    testWidgets('with no filter on, says nothing about filters and offers no '
        'reset', (tester) async {
      await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

      expect(find.text(t.watch.grid.empty), findsNothing);
      expect(find.text(t.watch.grid.reset), findsNothing);
      expect(find.text(t.watch.grid.idle), findsOneWidget);
    });

    testWidgets('with a filter on, blames the filters and resets them', (
      tester,
    ) async {
      final boards = [
        _board('g1', stake: 100),
        _board('g2', stake: 50),
        _board('g3', stake: 10),
      ];

      await _pump(
        tester,
        live: Stream.value(IList(boards)),
        seeded: boards,
        serverFiltered: const [],
        tweaks: const WatchTweaks(hasFeatured: false),
      );

      await tester.tap(find.text('Atomic'));
      await tester.pumpAndSettle();

      expect(find.text(t.watch.grid.empty), findsOneWidget);
      expect(find.text(t.watch.grid.idle), findsNothing);

      await tester.tap(find.text(t.watch.grid.reset));
      await tester.pumpAndSettle();

      expect(find.text(t.watch.grid.empty), findsNothing);
      expect(find.text('Live →'), findsNWidgets(3));
    });
  });
}
