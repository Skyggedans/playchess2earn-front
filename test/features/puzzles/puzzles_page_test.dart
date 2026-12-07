import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/pump_at.dart';
import '../../support/signed_in_puzzler.dart';

PuzzleModeInfo _mode(
  PuzzleMode key, {
  required bool isAvailable,
  bool isPopular = false,
  List<double> stakes = const [5, 10, 25],
}) => PuzzleModeInfo(
  key: key,
  seats: 1,
  stakes: key == PuzzleMode.free ? const [] : stakes,
  rakeBps: 800,
  isAvailable: isAvailable,
  isPopular: isPopular,
);

final _serverNow = DateTime(2026, 9, 11, 12);

PuzzleOpenSeat _seat(String tableId, PuzzleMode mode, double stake) =>
    PuzzleOpenSeat(
      tableId: tableId,
      mode: mode,
      stake: stake,
      pot: stake * 2,
      seats: 2,
      seatsTaken: 1,
      openedAt: _serverNow.subtract(const Duration(seconds: 45)),
      player: const PuzzleOpenSeatPlayer(nickname: 'rival', rating: 1500),
    );

PuzzleHub _hub({
  bool isPaidEnabled = false,
  bool isFreeAvailable = true,
  bool isDuelPopular = false,
  String? resumableSessionId,
  List<PuzzleOpenSeat> openSeats = const [],
  double earned7d = 184,
  double netEarned = 642,
  double youEarned = 642,
}) => PuzzleHub(
  resumableSessionId: resumableSessionId,
  openSeats: openSeats,
  serverNow: _serverNow,
  rating: 1486,
  dayStreak: 12,
  earned7d: earned7d,
  isFreeAvailable: isFreeAvailable,
  modes: [
    _mode(.free, isAvailable: true),
    _mode(.rush, isAvailable: isPaidEnabled),
    _mode(.duel, isAvailable: isPaidEnabled, isPopular: isDuelPopular),
    _mode(.race, isAvailable: isPaidEnabled),
    _mode(.tournament, isAvailable: isPaidEnabled),
  ],
  stats: PuzzleStats(
    rating: 1486,
    solved: 4127,
    winRatePercent: 63,
    dayStreak: 12,
    bestStreak: 31,
    netEarned: netEarned,
  ),
  leaderboard: PuzzleLeaderboard(
    top: const [
      PuzzleLeaderboardRow(
        rank: 1,
        nickname: 'kingslayer_x',
        solved: 8421,
        earned: 12640,
      ),
      PuzzleLeaderboardRow(
        rank: 2,
        nickname: 'lazymeercat616',
        title: 'IM',
        solved: 7204,
        earned: 9310,
      ),
      PuzzleLeaderboardRow(
        rank: 3,
        nickname: 'angryswan732',
        solved: 6890,
        earned: 7455,
      ),
    ],
    you: PuzzleLeaderboardRow(
      rank: 24,
      nickname: 'winged004',
      solved: 4127,
      earned: youEarned,
    ),
  ),
);

/// The hub after a bad week: every money figure the page draws is in the red.
PuzzleHub _hubInTheRed() => _hub(earned7d: -10, netEarned: -25, youEarned: -5);

/// Pumps the hub at a **window** width, scaled the way the app is — so 1440
/// here is the mockup's 1440, and `HubFrame` sees it as 1200 logical.
///
/// [availableUsd] stands in for the wallet — only the tests that open the
/// entry dialog, which reads the balance, need it.
Future<void> _pump(
  WidgetTester tester,
  PuzzleHub hub, {
  double width = 1400,
  double? availableUsd,
}) => pumpAtWidth(
  tester,
  width,
  const PuzzlesPage(),
  height: 2400,
  settle: const Duration(milliseconds: 200),
  scope: (shell) => ProviderScope(
    retry: (_, _) => null,
    overrides: [
      signedInPuzzler(),
      puzzleHubProvider.overrideWith((ref) async => hub),
      if (availableUsd != null)
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
    ],
    child: shell,
  ),
);

/// Pumps the hub behind a real [GoRouter], for the tests about where its links
/// lead. `/puzzles` is the page; the destinations are markers, so a test can
/// tell arrival apart from the page merely re-rendering.
///
/// Wrapped the way [pumpAtWidth] wraps — theme, locale, [GlobalUiScale] — so
/// the page lays out under the same width the app would hand it.
Future<GoRouter> _pumpRouted(
  WidgetTester tester,
  PuzzleHub hub, {
  double width = 1400,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/puzzles',
    routes: [
      GoRoute(
        path: '/puzzles',
        builder: (_, _) => const Scaffold(body: PuzzlesPage()),
      ),
      GoRoute(
        path: '/puzzles/:sessionId',
        builder: (_, state) => Scaffold(
          body: Text('session-${state.pathParameters['sessionId']}'),
        ),
      ),
      GoRoute(
        path: '/fair-play',
        builder: (_, _) => const Scaffold(body: Text('fair-play')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        signedInPuzzler(),
        puzzleHubProvider.overrideWith((ref) async => hub),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 200));

  return router;
}

/// Pumps the hub with a provider that counts how often it was asked, and lets
/// a test decide what the n-th ask (zero-based) gets back — a hub, a hub that
/// takes its time, or a throw.
///
/// [availableUsd] is the wallet, for the tests that open the entry dialog.
Future<void> _pumpCounting(
  WidgetTester tester,
  List<int> fetches, {
  Future<PuzzleHub> Function(int n)? fetch,
  double? availableUsd,
}) => pumpAtWidth(
  tester,
  1400,
  const PuzzlesPage(),
  height: 2400,
  settle: const Duration(milliseconds: 200),
  scope: (shell) => ProviderScope(
    retry: (_, _) => null,
    overrides: [
      signedInPuzzler(),
      puzzleHubProvider.overrideWith((ref) {
        final n = fetches.length;

        fetches.add(n);

        return fetch?.call(n) ?? Future.value(_hub());
      }),
      if (availableUsd != null)
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
    ],
    child: shell,
  ),
);

/// A hub with one open duel seat at 25, for the tests that go through Join.
PuzzleHub _hubWithSeat() =>
    _hub(isPaidEnabled: true, openSeats: [_seat('tbl-1', .duel, 25)]);

double? _headlineSize(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining('Solve puzzles')).style?.fontSize;

void main() {
  testWidgets('the hub shows every arena from the mockup', (tester) async {
    await _pump(tester, _hub(isPaidEnabled: true));

    expect(find.text('Target Rush'), findsOneWidget);
    expect(find.text('Puzzle Duel'), findsOneWidget);
    expect(find.text('Puzzle Race'), findsOneWidget);
    expect(find.text('Puzzle Tournament'), findsOneWidget);
  });

  testWidgets('and does not repeat the free puzzle it already offers', (
    tester,
  ) async {
    // The free mode comes down the wire like any other, but the masthead card
    // is where it lives — a fifth tile would offer the same thing twice and
    // make the section's own "4 staked modes" a lie.
    await _pump(tester, _hub(isPaidEnabled: true));

    expect(find.text('Free puzzle'), findsNothing);
    expect(find.text('4 staked modes'), findsOneWidget);
    expect(find.byType(PuzzleModeCard), findsNWidgets(4));
  });

  testWidgets('the arenas run in the design\'s order, not the enum\'s', (
    tester,
  ) async {
    await _pump(tester, _hub(isPaidEnabled: true));

    final names = tester
        .widgetList<PuzzleModeCard>(find.byType(PuzzleModeCard))
        .map((card) => (card.key! as ValueKey<PuzzleMode>).value)
        .toList();

    expect(names, [
      PuzzleMode.duel,
      PuzzleMode.tournament,
      PuzzleMode.rush,
      PuzzleMode.race,
    ]);
  });

  testWidgets('the popular badge lights on the mode the server named', (
    tester,
  ) async {
    // The mockup hard-codes Duel and Race as hot; the app takes the flag from
    // the wire instead, so a page that takes deposits never invents a crowd.
    await _pump(tester, _hub(isPaidEnabled: true, isDuelPopular: true));

    final badge = find.text('🔥 POPULAR');
    final duel = find.byKey(const ValueKey(PuzzleMode.duel));

    expect(badge, findsOneWidget);
    expect(find.descendant(of: duel, matching: badge), findsOneWidget);

    // `.mode-card.hot` also warms the border towards the arena's accent.
    final border =
        tester
                .widgetList<Container>(
                  find.descendant(of: duel, matching: find.byType(Container)),
                )
                .map((c) => c.decoration)
                .whereType<BoxDecoration>()
                .first
                .border!
            as Border;

    // The duel's accent is the mockup's `--bet-1` pink (EG-778).
    expect(border.top.color, Color.lerp(Palette.line, Palette.bet1, .38));
  });

  testWidgets('and stays dark on every mode the server did not', (
    tester,
  ) async {
    await _pump(tester, _hub(isPaidEnabled: true));

    expect(find.text('🔥 POPULAR'), findsNothing);
  });

  testWidgets('a mode the server has not enabled reads as Soon, not Play', (
    tester,
  ) async {
    // Availability is the server's call — a staked mode needs both the product
    // switch and money enforcement, and the client must never assume.
    await _pump(tester, _hub());

    expect(find.text('SOON'), findsNWidgets(4));
    // Nothing staked is playable, so no tile offers the call to action — the
    // free puzzle's own button lives in the masthead, not here.
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('the hero reports rating, streak and what the week paid', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('1486'), findsWidgets);
    expect(find.text('12🔥'), findsOneWidget);
    expect(find.text('184'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.text('−'), findsNothing);
  });

  testWidgets('a week in the red is drawn as a loss, not a gain', (
    tester,
  ) async {
    // The server can send a negative week; the hero used to draw a literal
    // green '+' before the absolute value, so -10 read as +10.
    await _pump(tester, _hubInTheRed());

    expect(find.text('+'), findsNothing);
    expect(find.text('10'), findsOneWidget);

    final minus = find.descendant(
      of: find.byType(PuzzleHeroBlock),
      matching: find.text('−'),
    );

    expect(minus, findsOneWidget);
    expect(tester.widget<Text>(minus).style?.color, Palette.red);
    expect(tester.widget<Text>(find.text('10')).style?.color, Palette.red);
  });

  testWidgets('a real 1440 window keeps the frame\'s 54', (tester) async {
    // `.fx-desktop h1` is 54 and `.fx-mobile h1` is 36 — rules of the frame,
    // not of the hero's own column. Under the app's 1.2 scale the hero shares
    // its row with the free card and is narrower than the phone rung on every
    // desktop window from 1229 to 1483 real px, so a decision taken from the
    // block's own room drew the mobile headline on the desktop frame.
    await _pump(tester, _hub(), width: 1440);

    expect(_headlineSize(tester), 54);
  });

  testWidgets('the headline changes frame at the phone rung of the window', (
    tester,
  ) async {
    // The phone rung is the mockup's 720 over the zoom, so the window that
    // reaches it is 720 itself, and the rung is inclusive on the phone side.
    await _pump(tester, _hub(), width: 720);

    expect(_headlineSize(tester), 36);

    await _pump(tester, _hub(), width: 721);

    expect(_headlineSize(tester), 54);
  });

  testWidgets('the free card offers today’s puzzle while it is unclaimed', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('Solve free puzzle'), findsOneWidget);
    expect(find.textContaining('Solved today'), findsNothing);
  });

  testWidgets('once today’s free puzzle is taken the card says so', (
    tester,
  ) async {
    await _pump(tester, _hub(isFreeAvailable: false));

    expect(find.textContaining('Solved today'), findsOneWidget);
    // Still playable — the streak is already safe, the copy just stops
    // promising something it no longer gives.
    expect(find.text('Solve another'), findsOneWidget);
  });

  testWidgets('the stats block and the leaderboard render the viewer’s row', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('4,127'), findsOneWidget);
    expect(find.text('63%'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('642'), findsNWidgets(2));
    expect(find.text('−'), findsNothing);
  });

  testWidgets('a negative net and a negative row keep their minus, in red', (
    tester,
  ) async {
    // Both tiles took `abs()` of the figure: a -25 lifetime and a -5 week on
    // the board read as 25 and 5 earned, in gold.
    await _pump(tester, _hubInTheRed());

    final netMinus = find.descendant(
      of: find.byType(MyPuzzleStatsBlock),
      matching: find.text('−'),
    );

    final rowMinus = find.descendant(
      of: find.byType(TopEarnersBlock),
      matching: find.text('−'),
    );

    expect(netMinus, findsOneWidget);
    expect(rowMinus, findsOneWidget);
    expect(tester.widget<Text>(netMinus).style?.color, Palette.red);
    expect(tester.widget<Text>(rowMinus).style?.color, Palette.red);
    expect(find.text('642'), findsNothing);

    final net = find.descendant(
      of: find.byType(MyPuzzleStatsBlock),
      matching: find.text('25'),
    );

    final row = find.descendant(
      of: find.byType(TopEarnersBlock),
      matching: find.text('5'),
    );

    expect(tester.widget<Text>(net).style?.color, Palette.red);
    expect(tester.widget<Text>(row).style?.color, Palette.red);
  });

  testWidgets('a titled earner wears the same badge as everywhere else', (
    tester,
  ) async {
    // The title has been on the wire since the row was modelled; the mockup
    // draws it (data.jsx has IM and FM on four of five rows) and the row did
    // not. One badge for the whole app, so it is the shared one.
    await _pump(tester, _hub());

    expect(find.byType(TitleBadge), findsOneWidget);
    expect(
      find.descendant(of: find.byType(TitleBadge), matching: find.text('IM')),
      findsOneWidget,
    );
  });

  testWidgets('the podium wears medals and the viewer keeps a yellow number', (
    tester,
  ) async {
    await _pump(tester, _hub());

    for (final rank in [1, 2, 3]) {
      final digit = find.descendant(
        of: find.byType(RankMedal),
        matching: find.text('$rank'),
      );

      expect(digit, findsOneWidget);
      expect(RankMedal.metalFor(rank), isNotNull);
      expect(tester.widget<Text>(digit).style?.color, RankMedal.metalFor(rank));
    }

    // The viewer's own row is highlighted as a whole; a medal on top of that
    // would be two accents fighting over one line, so its rank stays a digit.
    expect(find.byType(RankMedal), findsNWidgets(3));
    expect(tester.widget<Text>(find.text('24')).style?.color, Palette.yellow);
  });

  testWidgets('on a desktop the solve count shares the line with the name', (
    tester,
  ) async {
    await _pump(tester, _hub(), width: 1440);

    final name = tester.getCenter(find.text('kingslayer_x'));
    final solved = tester.getCenter(find.text('8,421 solved'));

    expect(solved.dy, moreOrLessEquals(name.dy, epsilon: 1));
    expect(solved.dx, greaterThan(name.dx));
  });

  testWidgets('on a phone the solve count moves under the name', (
    tester,
  ) async {
    // The 390 frame has no room for a third column, and hiding the count was
    // the old answer. It is the one number that says how the money was made,
    // so it now takes a second line instead of leaving.
    await _pump(tester, _hub(), width: 390);

    final name = find.text('kingslayer_x');
    final solved = find.text('8,421 solved');

    expect(solved, findsOneWidget);
    expect(
      tester.getTopLeft(solved).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(name).dy),
    );
    expect(tester.getTopLeft(solved).dx, tester.getTopLeft(name).dx);
  });

  testWidgets('the fair-play banner’s link opens the fair-play page', (
    tester,
  ) async {
    // The mockup's "How it works →" had a string in the bundle and nothing
    // drawn for it; now it is the one way from the hub to the page that says
    // what the banner's claims rest on.
    final router = await _pumpRouted(tester, _hub());

    final link = find.text('How it works →');

    expect(link, findsOneWidget);

    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/fair-play');
    expect(find.text('fair-play'), findsOneWidget);
  });

  testWidgets('the hub asks the server again every thirty seconds', (
    tester,
  ) async {
    // The live rail is a picture of the queue. Without this a table that
    // filled would keep ticking its ⏳ on the hub until the player left.
    final fetches = <int>[];
    final second = Completer<PuzzleHub>();

    await _pumpCounting(
      tester,
      fetches,
      fetch: (n) => n == 0 ? Future.value(_hub()) : second.future,
    );

    expect(fetches, hasLength(1));

    await tester.pump(const Duration(seconds: 29));

    expect(fetches, hasLength(1));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(fetches, hasLength(2));
    // The second answer has not come back yet, and the page is still the hub,
    // not a spinner: a refresh in flight does not blank the page.
    expect(second.isCompleted, isFalse);
    expect(find.textContaining('Solve puzzles'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    second.complete(_hub());
    await tester.pump();

    expect(find.textContaining('Solve puzzles'), findsOneWidget);
  });

  testWidgets('a refresh that fails keeps the hub it had', (tester) async {
    // Once a page refreshes on its own, a flaky connection would have swapped
    // a hub with money on it — resume strip, arenas, live rail — for one line
    // of "Something went wrong" every time a tick failed. The last good hub
    // stays; the next tick asks again.
    final fetches = <int>[];

    await _pumpCounting(
      tester,
      fetches,
      fetch: (n) => n == 0
          ? Future.value(_hub(resumableSessionId: 'abc'))
          : Future.error(Exception('offline')),
    );

    expect(find.byType(PuzzleResumeStrip), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    await tester.pump();

    expect(fetches, hasLength(2));
    expect(find.textContaining('Solve puzzles'), findsOneWidget);
    expect(find.byType(PuzzleResumeStrip), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);
  });

  testWidgets('the entry dialog survives a refresh', (tester) async {
    // A player who has the dialog open when the tick lands must not lose it —
    // nor the page beneath it. A rebuild that reset the hub's hooks, or a
    // route popped on new data, would take both.
    final fetches = <int>[];

    await _pumpCounting(
      tester,
      fetches,
      fetch: (_) => Future.value(_hubWithSeat()),
      availableUsd: 100,
    );

    final join = find.text('Join · 25');

    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Find opponent · 25'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();

    expect(fetches, hasLength(2));
    expect(find.text('Find opponent · 25'), findsOneWidget);
    expect(find.textContaining('Solve puzzles'), findsOneWidget);
  });

  testWidgets(
    'Join on a seat in a mode this build does not know does nothing',
    (tester) async {
      // A newer backend mode decodes to `.unknown`, which the hub's mode list
      // never carries. The card still draws; its Join must be a no-op, not a
      // StateError out of the tap handler.
      await _pump(
        tester,
        _hub(isPaidEnabled: true, openSeats: [_seat('tbl-9', .unknown, 25)]),
        availableUsd: 100,
      );

      final join = find.text('Join · 25');

      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Find opponent · 25'), findsNothing);
    },
  );

  testWidgets('joining a live seat opens the entry dialog on its stake', (
    tester,
  ) async {
    // The seat was opened at 25; making the player find 25 again in the
    // dialog would be asking a question the card already answered.
    await _pump(tester, _hubWithSeat(), availableUsd: 100);

    final join = find.text('Join · 25');

    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Find opponent · 25'), findsOneWidget);
  });

  testWidgets('a session left mid-way gets a strip at the top of the hub', (
    tester,
  ) async {
    // The server has said which session is still ours. Without this the only
    // way back was the address bar, and every other Play on the hub answered
    // 409 while the guard still held the old table.
    await _pump(tester, _hub(resumableSessionId: 'abc'));

    final strip = find.byType(PuzzleResumeStrip);

    expect(strip, findsOneWidget);
    expect(find.text('A staked session is waiting for you'), findsOneWidget);
    expect(find.text('Resume session'), findsOneWidget);

    // First thing on the page: above the hero, not tucked under the arenas.
    expect(
      tester.getBottomLeft(strip).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.textContaining('Solve puzzles')).dy,
      ),
    );
  });

  testWidgets('no session to pick up, no strip', (tester) async {
    await _pump(tester, _hub());

    expect(find.byType(PuzzleResumeStrip), findsNothing);
    expect(find.text('Resume session'), findsNothing);
  });

  testWidgets('the strip’s button opens that session', (tester) async {
    final router = await _pumpRouted(tester, _hub(resumableSessionId: 'abc'));

    await tester.tap(find.text('Resume session'));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/puzzles/abc');
    expect(find.text('session-abc'), findsOneWidget);
  });

  testWidgets('on a phone the strip stacks its button under the copy', (
    tester,
  ) async {
    // A 390 frame cannot hold two lines of copy and a button side by side; the
    // button takes a full row beneath, the way the free card's does.
    await _pump(tester, _hub(resumableSessionId: 'abc'), width: 390);

    final title = find.text('A staked session is waiting for you');
    final button = find.text('Resume session');

    expect(
      tester.getTopLeft(button).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
    );
  });

  testWidgets('on a desktop the strip keeps its button on the copy’s line', (
    tester,
  ) async {
    await _pump(tester, _hub(resumableSessionId: 'abc'), width: 1440);

    final title = find.text('A staked session is waiting for you');
    final button = find.text('Resume session');

    expect(
      tester.getCenter(button).dx,
      greaterThan(tester.getCenter(title).dx),
    );
    expect(
      tester.getTopLeft(button).dy,
      lessThan(tester.getBottomLeft(title).dy),
    );
  });

  testWidgets('on a desktop the link shares the banner’s one line', (
    tester,
  ) async {
    await _pump(tester, _hub(), width: 1440);

    final link = tester.getCenter(find.text('How it works →'));
    final text = tester.getCenter(find.textContaining('Moves are checked'));

    expect(link.dy, moreOrLessEquals(text.dy, epsilon: 1));
    expect(link.dx, greaterThan(text.dx));
  });

  testWidgets(
    'on a phone the link takes the first row and the text the second',
    (tester) async {
      // `.fx-mobile .fairplay-banner` wraps: the shield and the link share the
      // first row, the link pushed to the right edge, and the text takes a full
      // row of its own beneath them.
      await _pump(tester, _hub(), width: 390);

      final shield = find.byIcon(Icons.verified_user_outlined);
      final link = find.text('How it works →');
      final text = find.textContaining('Moves are checked');

      expect(
        tester.getCenter(link).dy,
        moreOrLessEquals(tester.getCenter(shield).dy, epsilon: 1),
      );
      expect(
        tester.getTopLeft(text).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(link).dy),
      );
      expect(tester.getTopLeft(text).dx, tester.getTopLeft(shield).dx);
    },
  );

  testWidgets('the banner’s link is a thumb-sized target, not a glyph box', (
    tester,
  ) async {
    // 13 px text is the banner's one interactive thing. The hit box is padded
    // to the same 44 the live cards give their Join — and a tap in that padding,
    // well off the glyphs, still opens the page.
    final router = await _pumpRouted(tester, _hub(), width: 390);

    final tappable = find.ancestor(
      of: find.text('How it works →'),
      matching: find.byType(GestureDetector),
    );

    await tester.ensureVisible(tappable);

    expect(tester.getSize(tappable).height, greaterThanOrEqualTo(44));

    await tester.tapAt(tester.getTopLeft(tappable) + const Offset(2, 2));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/fair-play');
  });

  testWidgets('a rank past the podium is centred under the medals', (
    tester,
  ) async {
    // `.rank { text-align: center }`: the "you" row centres its own digits, so
    // a top row that left-aligned its number would put two columns of digits
    // in the same list at two x positions.
    await _pump(
      tester,
      _hub().copyWith(
        leaderboard: PuzzleLeaderboard(
          top: [
            ..._hub().leaderboard.top,
            const PuzzleLeaderboardRow(
              rank: 4,
              nickname: 'fourth',
              solved: 6000,
              earned: 7000,
            ),
          ],
          you: _hub().leaderboard.you,
        ),
      ),
    );

    final fourth = find.descendant(
      of: find.byType(RankMedal),
      matching: find.text('4'),
    );

    expect(fourth, findsOneWidget);
    expect(tester.widget<Text>(fourth).textAlign, TextAlign.center);
    expect(
      tester.getCenter(fourth).dx,
      moreOrLessEquals(tester.getCenter(find.text('24')).dx, epsilon: 1),
    );
  });
}
