import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row.dart';

final _serverNow = DateTime.utc(2026, 8, 25, 3);

final _card = TournamentCard(
  id: 'arena-1',
  name: 'Sunday Blitz',
  slug: 'arena-1',
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 2000,
  startsAt: _serverNow.add(const Duration(hours: 2)),
  endsAt: _serverNow.add(const Duration(hours: 3)),
  durationMins: 60,
  playerCount: 64,
  maxPlayers: 200,
  prizeModel: .free,
  entryFee: 5,
  prizePool: 1200,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  isReminded: false,
  serverNow: _serverNow,
);

/// The brand's kit colour, as the lobby receives it — a hex string, not a
/// `Color`, because that is what the row has to parse.
const _accentHex = '#c9d645';

/// A sponsor the organizer merely thanked: a name and a colour, no account.
final _credited = _card.copyWith(
  sponsorName: 'Nordwing',
  sponsorAccent: _accentHex,
);

/// A registered brand: the same, plus a page of its own to link to.
final _branded = _credited.copyWith(sponsorSlug: 'nordwing');

/// The compact body draws the speed glyph a notch smaller than the full row —
/// the cheapest honest signal for which of the two branches rendered.
double _glyphSize(WidgetTester tester) =>
    tester.widget<Icon>(find.byIcon(SpeedGlyph.iconFor(.blitz))).size!;

/// The row's own box — the one with the 3px speed-coloured left border and
/// nothing on the other three sides. The card's CTA also draws a border once
/// the player is in or the event is over, but on all four sides.
Container _rowBox(WidgetTester tester) => tester.widget<Container>(
  find.byWidgetPredicate((w) {
    if (w is! Container) return false;

    final decoration = w.decoration;

    if (decoration is! BoxDecoration) return false;

    final border = decoration.border;

    return border is Border &&
        border.left.width == 3 &&
        border.top == BorderSide.none;
  }),
);

Color? _rowTint(WidgetTester tester) =>
    (_rowBox(tester).decoration as BoxDecoration?)?.color;

/// The 8px brand dot before the name.
Finder _dot(Color accent) => find.byWidgetPredicate(
  (w) =>
      w is Container &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).shape == .circle &&
      (w.decoration as BoxDecoration).color == accent,
);

/// Every `InkWell` above the sponsor tag, nearest first.
Finder _tagInkWells() =>
    find.ancestor(of: find.byType(Pill), matching: find.byType(InkWell));

/// The row is given a known *area*, not a known window: that is the width it
/// actually decides on, and the difference is the point of the change.
Future<void> _pumpAt(
  WidgetTester tester,
  double area, {
  TournamentCard? card,
}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  // A ProviderScope since EG-785: a registered brand's tag reports to the
  // sponsor beacon.
  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: area,
                child: TournamentRow(card: card ?? _card, onTap: () {}),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('a laptop-wide area gets the full eight-column row', (
    tester,
  ) async {
    await _pumpAt(tester, 1000);

    expect(_glyphSize(tester), 18);
  });

  testWidgets('a phone gets the card body', (tester) async {
    await _pumpAt(tester, 390);

    expect(_glyphSize(tester), 16);
  });

  testWidgets('the switch happens at the phone rung, not at 1200', (
    tester,
  ) async {
    // The row is padded, so the branch flips a little above the rung itself —
    // what matters is that a 900px area is no longer treated as a phone.
    await _pumpAt(tester, Breakpoints.phone);

    expect(_glyphSize(tester), 16);

    await _pumpAt(tester, 900);

    expect(_glyphSize(tester), 18);
  });

  group('a sponsored row carries the brand', () {
    final accent = sponsorAccent(_accentHex);

    testWidgets(
      'the wide row is tinted in the accent and starts with its dot',
      (tester) async {
        await _pumpAt(tester, 1000, card: _credited);

        expect(_rowTint(tester), accent.withValues(alpha: 0.07));
        expect(_dot(accent), findsOneWidget);
      },
    );

    testWidgets(
      'the phone card is tinted in the accent and starts with its dot',
      (tester) async {
        await _pumpAt(tester, 390, card: _credited);

        expect(_rowTint(tester), accent.withValues(alpha: 0.07));
        expect(_dot(accent), findsOneWidget);
      },
    );

    testWidgets('a joined phone card keeps the tint under its bordered CTA', (
      tester,
    ) async {
      // Once the player is in, the CTA draws a border of its own; the tint
      // must still be read off the row's box, not the button's.
      await _pumpAt(tester, 390, card: _credited.copyWith(isJoined: true));

      expect(_rowTint(tester), accent.withValues(alpha: 0.07));
    });

    testWidgets('an unsponsored row has neither tint nor dot', (tester) async {
      await _pumpAt(tester, 1000);

      expect(_rowTint(tester), isNull);
      expect(_dot(accent), findsNothing);
      expect(find.byType(Pill), findsNothing);
    });

    testWidgets('the sponsor tag reads in the accent, not the house gold', (
      tester,
    ) async {
      await _pumpAt(tester, 1000, card: _credited);

      final tag = tester.renderObject<RenderParagraph>(find.text('Sponsored'));

      expect(tag.text.style!.color, accent);
    });

    testWidgets('a dark accent keeps the tag readable on the card', (
      tester,
    ) async {
      // The wash still carries the brand; the ink falls back to what reads
      // on navy, as the hero band does.
      await _pumpAt(
        tester,
        1000,
        card: _credited.copyWith(sponsorAccent: '#1f3a8a'),
      );

      final tag = tester.renderObject<RenderParagraph>(find.text('Sponsored'));

      expect(tag.text.style!.color, inkOn(Palette.navy2));
      expect(tag.text.style!.color, isNot(sponsorAccent('#1f3a8a')));
    });

    testWidgets('the clock keeps its full text whenever it fits', (
      tester,
    ) async {
      // The clock yields only when it must: with room for the chip and the
      // prize beside it, none of it is cut. (Under the test font the clock
      // alone is about 170px, so this is a real squeeze, not a wide desk.)
      await _pumpAt(tester, 380, card: _credited.copyWith(prizePool: 185));

      final clock = tester.renderObject<RenderParagraph>(
        find.textContaining(' – '),
      );

      expect(tester.takeException(), isNull);
      expect(clock.didExceedMaxLines, isFalse);
    });

    testWidgets('the phone card fits the width the sponsored group leaves', (
      tester,
    ) async {
      // A 390 phone reaches the layout as 325 once scaled; the group's card
      // and the row's own padding leave the compact body about 270. The clock
      // line used to overflow there under the test font.
      await _pumpAt(tester, 270, card: _credited.copyWith(prizePool: 12500));

      expect(tester.takeException(), isNull);
      expect(find.text('Sponsored'), findsOneWidget);
    });

    testWidgets('the brand tint beats the running-now tint', (tester) async {
      // Two tints on one row would read as a third colour nobody chose; a
      // sponsored event stays in its brand while it runs.
      await _pumpAt(tester, 1000, card: _credited.copyWith(status: .running));

      expect(_rowTint(tester), accent.withValues(alpha: 0.07));
      expect(_rowTint(tester), isNot(Palette.yellowFill08));
    });

    testWidgets('a running row without a sponsor keeps the yellow wash', (
      tester,
    ) async {
      await _pumpAt(tester, 1000, card: _card.copyWith(status: .running));

      expect(_rowTint(tester), Palette.yellowFill08);
    });
  });

  group('the sponsor tag is the one place the row does not expand', () {
    testWidgets('a credited sponsor gets the tag and no link', (tester) async {
      // No account here means no page to link to; the only InkWell above the
      // tag is the row's own.
      await _pumpAt(tester, 1000, card: _credited);

      expect(_tagInkWells(), findsOneWidget);
      expect(find.byType(Tooltip), findsNothing);
    });

    testWidgets("a registered brand's tag links to its page", (tester) async {
      await _pumpAt(tester, 1000, card: _branded);

      expect(_tagInkWells(), findsNWidgets(2));
      expect(find.byType(Tooltip), findsOneWidget);

      final link = tester.widget<InkWell>(_tagInkWells().first);

      expect(link.onTap, isNotNull);
      expect(link.borderRadius, const BorderRadius.all(Radius.circular(999)));
    });

    testWidgets('the phone card links its tag the same way', (tester) async {
      await _pumpAt(tester, 390, card: _branded);

      expect(_tagInkWells(), findsNWidgets(2));
      expect(find.byType(Tooltip), findsOneWidget);
    });
  });
}
