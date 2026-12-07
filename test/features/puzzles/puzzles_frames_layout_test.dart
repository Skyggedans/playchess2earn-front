import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';

import '../../support/pump_at.dart';
import '../../support/signed_in_puzzler.dart';

/// The two frames the design hands over: a desktop 1440 and a mobile 390.
///
/// `design/Puzzles Frames.html` renders the hub at hard pixels on exactly these
/// two widths so Figma and Flutter can be held against each other. What is
/// pinned here is the geometry that stand asserts — column counts, which blocks
/// sit beside which, and the ratios the mockup's `fr` units work out to — not
/// the presence of widgets, which `puzzles_page_test.dart` already covers.
///
/// **The widths are the device's; the numbers they produce are the layout's.**
/// The app lays out inside [GlobalUiScale], so a 1440 desktop reaches the page
/// as 1200 logical pixels and a 390 phone as 325, and the content column is
/// what the gutter leaves of those — never the mockup's own 1344 and 358,
/// which are real pixels that the zoom goes on to render these at. The ratios
/// and the column counts read the same in either unit, which is why they are
/// what this file pins; the absolute numbers are the mockup's divided by
/// [GlobalUiScale.factor].
///
/// Every number below is therefore logical: `1200 − 44` of content at 1440,
/// and `325 − 32` at 390.
const _desktopContent = 1156.0;
const _mobileContent = 293.0;

PuzzleModeInfo _mode(PuzzleMode key) => PuzzleModeInfo(
  key: key,
  seats: 1,
  stakes: key == PuzzleMode.free ? const [] : const [5, 10, 25],
  rakeBps: 800,
  isAvailable: true,
);

final _hub = PuzzleHub(
  rating: 1486,
  dayStreak: 12,
  earned7d: 184,
  isFreeAvailable: true,
  modes: [],
  stats: PuzzleStats(
    rating: 1486,
    solved: 4127,
    winRatePercent: 63,
    dayStreak: 12,
    bestStreak: 31,
    netEarned: 642,
  ),
  leaderboard: PuzzleLeaderboard(
    top: [
      PuzzleLeaderboardRow(
        rank: 1,
        nickname: 'kingslayer_x',
        solved: 8421,
        earned: 12640,
      ),
    ],
    you: PuzzleLeaderboardRow(
      rank: 24,
      nickname: 'winged004',
      solved: 4127,
      earned: 642,
    ),
  ),
  // A seat has to be open or the live block renders nothing at all, and the
  // assertion that it comes last would pass without ever seeing it.
  openSeats: [
    PuzzleOpenSeat(
      tableId: 'tbl-1',
      mode: .duel,
      stake: 5,
      pot: 10,
      seats: 2,
      seatsTaken: 1,
      openedAt: DateTime(2026, 8, 1, 10),
      player: const PuzzleOpenSeatPlayer(
        nickname: 'lazymeercat616',
        rating: 1512,
      ),
    ),
  ],
);

PuzzleHub _hubWithModes() => _hub.copyWith(
  modes: [
    _mode(PuzzleMode.free),
    _mode(PuzzleMode.rush),
    _mode(PuzzleMode.duel),
    _mode(PuzzleMode.race),
    _mode(PuzzleMode.tournament),
  ],
);

Future<void> _pumpFrame(WidgetTester tester, double width, {PuzzleHub? hub}) =>
    pumpAtWidth(
      tester,
      width,
      const PuzzlesPage(),
      height: width > 1000 ? 2640 : 3480,
      settle: const Duration(milliseconds: 200),
      scope: (shell) => ProviderScope(
        // Riverpod 3 retries a failed provider, which would hang pumpAndSettle.
        retry: (_, _) => null,
        overrides: [
          signedInPuzzler(),
          puzzleHubProvider.overrideWith((ref) async => hub ?? _hubWithModes()),
        ],
        child: shell,
      ),
    );

const _statLabels = ['Solved', 'Win rate', 'Best streak', 'Net result'];

/// Where a widget sits, in the space the app lays out in.
///
/// [WidgetTester.getTopLeft] walks out to the real window, so it comes back
/// multiplied by [GlobalUiScale.factor], while [WidgetTester.getSize] is the
/// render object's own and does not. Mixing the two in one expectation — a gap
/// between two measured rects, a width against a named constant — is the way
/// this file read 28.8 where the design says 24. Everything here goes through
/// [_at] and [_rect] so that every number in an expectation is logical.
///
/// Dividing by 1.2 does not land exactly, so a gap between two of these
/// carries float noise (an 18 arrives as 18.000000000000057) and is asserted
/// with a tolerance. A tolerance of a hundredth still fails a position that is
/// out by the factor, which is the mistake worth catching.
Offset _at(WidgetTester tester, Finder finder) =>
    tester.getTopLeft(finder) / GlobalUiScale.factor;

/// A widget's logical box: [_at] for where it is, `getSize` for how big.
Rect _rect(WidgetTester tester, Finder finder) =>
    _at(tester, finder) & tester.getSize(finder);

Finder _tile(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(Container)).first;

Iterable<double> _tileTops(WidgetTester tester) =>
    _statLabels.map((label) => _at(tester, _tile(label)).dy);

double _tileWidth(WidgetTester tester, String label) =>
    tester.getSize(_tile(label)).width;

double? _headlineSize(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining('Solve puzzles')).style?.fontSize;

/// The frame's bottom inset, read off the [Padding] that [PageContent] renders
/// rather than the field it keeps to itself.
double _bottomInset(WidgetTester tester) => tester
    .widget<Padding>(
      find
          .descendant(
            of: find.byType(PageContent),
            matching: find.byType(Padding),
          )
          .first,
    )
    .padding
    .resolve(.ltr)
    .bottom;

Iterable<double> _tops(WidgetTester tester, Finder finder) =>
    finder.evaluate().map((e) => _at(tester, find.byWidget(e.widget)).dy);

/// How far the hero's top edge sits below the frame's content top — the
/// `.app-wrap` inset plus `.puz-hero`'s own top margin, which the mockup
/// stacks rather than merging.
double _heroInset(WidgetTester tester) =>
    _at(tester, find.byType(PuzzleHeroBlock)).dy -
    _at(tester, find.byType(PageContent)).dy;

/// The inset a block's outermost box paints — the [Container] a
/// [SurfaceCard] or a card renders, read off the widget rather than measured.
EdgeInsets _boxInset(WidgetTester tester, Finder block) => tester
    .widget<Container>(
      find.descendant(of: block, matching: find.byType(Container)).first,
    )
    .padding!
    .resolve(.ltr);

/// The y of a text's alphabetic baseline on the screen.
double _baselineOf(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);

  // Dry, because the wet one may only be asked during the parent's layout —
  // and logical, because the baseline it returns is, while the offset is not.
  return _at(tester, finder).dy +
      box.getDryBaseline(box.constraints, .alphabetic)!;
}

/// The coin glyph's height — its `size`; the width carries the SVG's aspect.
double _coinSizeIn(WidgetTester tester, Finder block) => tester
    .getSize(find.descendant(of: block, matching: find.byType(Coin)).first)
    .height;

double _ledeSize(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!.fontSize!;

void main() {
  group('desktop 1440', () {
    testWidgets('the four arenas fit one row', (tester) async {
      await _pumpFrame(tester, 1440);

      final cards = find.byType(PuzzleModeCard);

      expect(cards, findsNWidgets(4));
      expect(_tops(tester, cards).toSet(), hasLength(1));
      expect(tester.getSize(cards.first).width, closeTo(277, .5));
    });

    testWidgets('the headline is the frame\'s 54, not the phone\'s 36', (
      tester,
    ) async {
      await _pumpFrame(tester, 1440);

      expect(_headlineSize(tester), 54);
    });

    testWidgets('the frame ends 56 below the last block', (tester) async {
      await _pumpFrame(tester, 1440);

      expect(_bottomInset(tester), 56);
    });

    testWidgets(
      'the hero starts 52 below the content top: 28 plus its own 24',
      (tester) async {
        await _pumpFrame(tester, 1440);

        expect(_heroInset(tester), closeTo(52, .01));
      },
    );

    testWidgets('a card and a panel both inset 20', (tester) async {
      await _pumpFrame(tester, 1440);

      expect(
        _boxInset(tester, find.byType(PuzzleModeCard).first),
        const EdgeInsets.all(20),
      );
      expect(
        _boxInset(tester, find.byType(FreePuzzleCard)),
        const EdgeInsets.all(20),
      );
      expect(
        _boxInset(tester, find.byType(MyPuzzleStatsBlock)),
        const EdgeInsets.all(20),
      );
    });

    testWidgets('the masthead splits 1.6fr to 1fr, as the mockup does', (
      tester,
    ) async {
      await _pumpFrame(tester, 1440);

      final hero = _rect(tester, find.byType(PuzzleHeroBlock));
      final free = _rect(tester, find.byType(FreePuzzleCard));

      expect(free.top, hero.top);
      expect(free.left, greaterThan(hero.left));
      expect(hero.width / free.width, closeTo(1.6, .01));
      expect(hero.width + 22 + free.width, closeTo(_desktopContent, .5));
    });

    testWidgets('the week and the leaders split 1.1fr to 1fr', (tester) async {
      await _pumpFrame(tester, 1440);

      final stats = _rect(tester, find.byType(MyPuzzleStatsBlock));
      final earners = _rect(tester, find.byType(TopEarnersBlock));

      expect(earners.top, stats.top);
      expect(stats.width / earners.width, closeTo(1.1, .01));
      expect(stats.width + 18 + earners.width, closeTo(_desktopContent, .5));
    });

    testWidgets('the week reads as four tiles across', (tester) async {
      await _pumpFrame(tester, 1440);

      expect(_tileTops(tester).toSet(), hasLength(1));
      // The panel is 596.10 wide less its 20px inset and the 1px border CSS
      // counts too, so four tiles at a 12 gap come to 129.52 each.
      expect(_tileWidth(tester, 'Solved'), closeTo(129.52, .1));
    });

    testWidgets('the live seats come last, after the week and the leaders', (
      tester,
    ) async {
      await _pumpFrame(tester, 1440);

      final live = _at(tester, find.byType(LiveSeatsBlock)).dy;

      expect(live, greaterThan(_at(tester, find.byType(TopEarnersBlock)).dy));
      expect(
        live,
        greaterThan(_at(tester, find.byType(MyPuzzleStatsBlock)).dy),
      );
    });

    testWidgets('the ledes are body-size, the coins the mockup\'s, and the '
        'panel head owns its 16', (tester) async {
      await _pumpFrame(tester, 1440);

      // `.muted` inherits the body's 16 (hub.jsx:73,86); the hero's Money is
      // 16 and Net result's is 20 (hub.jsx:55,91); `.panel-head` keeps 16
      // beneath it (hub.css:48).
      expect(_ledeSize(tester, '4 staked modes'), 16);
      expect(_ledeSize(tester, 'all time'), 16);
      expect(_coinSizeIn(tester, find.byType(PuzzleHeroBlock)), 16);
      expect(_coinSizeIn(tester, find.byType(MyPuzzleStatsBlock)), 20);
      expect(
        tester
            .widget<Padding>(
              find
                  .descendant(
                    of: find.byType(PanelHead).first,
                    matching: find.byType(Padding),
                  )
                  .first,
            )
            .padding
            .resolve(.ltr)
            .bottom,
        16,
      );
    });

    testWidgets('a title and its lede share a baseline, as the mockup aligns '
        'them', (tester) async {
      // `.section-head` and `.panel-head` are `align-items: baseline`; with a
      // 16px lede against a 26px title, bottom-aligning them drops the lede
      // four pixels below the title's baseline.
      await _pumpFrame(tester, 1440);

      expect(
        _baselineOf(tester, find.text('4 staked modes')),
        closeTo(_baselineOf(tester, find.text('Choose a mode')), .5),
      );
      expect(
        _baselineOf(tester, find.text('all time')),
        closeTo(_baselineOf(tester, find.text('Your puzzle stats')), .5),
      );
    });

    testWidgets('a resume strip gives way to the hero\'s own margin, not to '
        'both', (tester) async {
      // Two adjacent margins collapse in the mockup's box model; stacking the
      // strip's gap on the hero's 24 gave 46, wider than anything on the hub.
      await _pumpFrame(
        tester,
        1440,
        hub: _hubWithModes().copyWith(resumableSessionId: 'abc'),
      );

      final strip = _rect(tester, find.byType(PuzzleResumeStrip));
      final hero = _rect(tester, find.byType(PuzzleHeroBlock));

      expect(hero.top - strip.bottom, closeTo(24, .01));
    });
  });

  group('mobile 390', () {
    testWidgets('the arenas fall to a single column as wide as the frame', (
      tester,
    ) async {
      await _pumpFrame(tester, 390);

      final cards = find.byType(PuzzleModeCard);

      expect(cards, findsNWidgets(4));
      expect(_tops(tester, cards).toSet(), hasLength(4));
      expect(tester.getSize(cards.first).width, closeTo(_mobileContent, .5));
    });

    testWidgets('the headline drops to the frame\'s 36', (tester) async {
      await _pumpFrame(tester, 390);

      expect(_headlineSize(tester), 36);
    });

    testWidgets('the frame ends 40 below the last block', (tester) async {
      await _pumpFrame(tester, 390);

      expect(_bottomInset(tester), 40);
    });

    testWidgets(
      'the hero starts 36 below the content top: 18 plus its own 18',
      (tester) async {
        await _pumpFrame(tester, 390);

        expect(_heroInset(tester), closeTo(36, .01));
      },
    );

    testWidgets('the cards keep their 20 while the panels tighten to 16', (
      tester,
    ) async {
      // `.fx-mobile .panel { padding: 16px }` names the panel alone;
      // `.mode-card` and `.hero-free` stay at their own 20.
      await _pumpFrame(tester, 390);

      expect(
        _boxInset(tester, find.byType(PuzzleModeCard).first),
        const EdgeInsets.all(20),
      );
      expect(
        _boxInset(tester, find.byType(FreePuzzleCard)),
        const EdgeInsets.all(20),
      );
      expect(
        _boxInset(tester, find.byType(MyPuzzleStatsBlock)),
        const EdgeInsets.all(16),
      );
    });

    testWidgets('the masthead stacks, the free card under the headline', (
      tester,
    ) async {
      await _pumpFrame(tester, 390);

      final hero = _rect(tester, find.byType(PuzzleHeroBlock));
      final free = _rect(tester, find.byType(FreePuzzleCard));

      expect(free.left, hero.left);
      expect(free.top, greaterThan(hero.top));
      expect(free.width, closeTo(_mobileContent, .5));
    });

    testWidgets('the week and the leaders stack too', (tester) async {
      await _pumpFrame(tester, 390);

      final stats = _rect(tester, find.byType(MyPuzzleStatsBlock));
      final earners = _rect(tester, find.byType(TopEarnersBlock));

      expect(earners.left, stats.left);
      expect(earners.top, greaterThan(stats.top));
    });

    testWidgets('the week folds to two tiles by two', (tester) async {
      await _pumpFrame(tester, 390);

      final tops = _tileTops(tester).toList();

      expect(tops.toSet(), hasLength(2));
      expect(tops[1], tops[0]);
      expect(tops[2], greaterThan(tops[0]));
      expect(tops[3], tops[2]);
      // 293 less the 16px inset and the border, two tiles at a 10 gap.
      expect(_tileWidth(tester, 'Solved'), closeTo(124.5, .1));
    });

    testWidgets('the live seats are still the last thing on the page', (
      tester,
    ) async {
      await _pumpFrame(tester, 390);

      expect(
        _at(tester, find.byType(LiveSeatsBlock)).dy,
        greaterThan(_at(tester, find.byType(TopEarnersBlock)).dy),
      );
    });

    testWidgets('on the phone the strip and the hero are 18 apart', (
      tester,
    ) async {
      await _pumpFrame(
        tester,
        390,
        hub: _hubWithModes().copyWith(resumableSessionId: 'abc'),
      );

      final strip = _rect(tester, find.byType(PuzzleResumeStrip));
      final hero = _rect(tester, find.byType(PuzzleHeroBlock));

      expect(hero.top - strip.bottom, closeTo(18, .01));
    });
  });
}
