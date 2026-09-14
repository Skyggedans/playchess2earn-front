import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/theme/text_styles.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_hero_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

import 'tournament_fixtures.dart';

/// A sponsored event wears the brand: the header is a solid band in the
/// accent, and the title moves up into it. An unsponsored one keeps the plain
/// header it always had.
const _accent = '#c9d645';

/// The one box the hero decorates with a gradient — the band.
Finder get _band => find.byWidgetPredicate(
  (w) => w is Container && (w.decoration as BoxDecoration?)?.gradient != null,
);

Color _textColor(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color!;

void main() {
  group('a sponsored event', () {
    testWidgets('gets a solid band with the logo and the title in it', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture(sponsorName: 'Nordwing', sponsorAccent: _accent),
      );

      final accent = sponsorAccent(_accent);

      expect(_band, findsOneWidget);
      expect(
        (tester.widget<Container>(_band).decoration! as BoxDecoration).gradient,
        isA<LinearGradient>().having(
          (g) => g.colors.first,
          'the accent',
          accent,
        ),
      );
      expect(find.byType(BrandLogo), findsOneWidget);
      expect(find.text('NORDWING'), findsOneWidget);
      expect(
        find.descendant(of: _band, matching: find.text('Friday Night Blitz')),
        findsOneWidget,
      );
      expect(_textColor(tester, 'Friday Night Blitz'), onAccent(accent));
      expect(_textColor(tester, 'NORDWING'), onAccentDim(accent));
      expect(find.text('Sponsored'), findsOneWidget);
    });

    testWidgets('says what the brand adds when it adds something', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture(sponsorName: 'Nordwing', sponsorBoost: 500),
      );

      expect(find.textContaining('500'), findsOneWidget);
    });

    testWidgets(
      'links the band to the brand page only for a registered brand',
      (tester) async {
        await _pump(
          tester,
          tournamentFixture(sponsorName: 'Nordwing', sponsorSlug: 'nordwing'),
        );

        expect(
          find.ancestor(of: _band, matching: find.byType(InkWell)),
          findsOneWidget,
        );
        expect(find.text('About the sponsor →'), findsOneWidget);

        await _pump(tester, tournamentFixture(sponsorName: 'Nordwing'));

        expect(
          find.ancestor(of: _band, matching: find.byType(InkWell)),
          findsNothing,
        );
        expect(find.text('About the sponsor →'), findsNothing);
      },
    );

    testWidgets('goes solid on a phone and inks the credit for the accent', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture(
          sponsorName: 'Nordwing',
          sponsorAccent: _accent,
          sponsorSlug: 'nordwing',
          sponsorBoost: 500,
        ),
        width: 360,
      );

      final accent = sponsorAccent(_accent);

      final gradient =
          (tester.widget<Container>(_band).decoration! as BoxDecoration)
                  .gradient!
              as LinearGradient;

      expect(gradient.stops, [0, 1, 1]);
      expect(_textColor(tester, 'Sponsored'), onAccent(accent));
      expect(_textColor(tester, 'About the sponsor →'), onAccent(accent));
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the credit off the accent on the split band', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture(
          sponsorName: 'Nordwing',
          sponsorAccent: _accent,
          sponsorSlug: 'nordwing',
          sponsorBoost: 500,
        ),
      );

      final accent = sponsorAccent(_accent);
      final band = tester.getRect(_band);
      final stop = band.left + band.width * 0.63;

      expect(_textColor(tester, 'Sponsored'), accent);
      expect(_textColor(tester, 'About the sponsor →'), accent);
      // Everything of the credit starts past the hard stop...
      expect(tester.getRect(find.text('Sponsored')).left, greaterThan(stop));
      expect(
        tester.getRect(find.textContaining('500')).left,
        greaterThan(stop),
      );
      // ...and the title never reaches it.
      expect(
        tester.getRect(find.text('Friday Night Blitz')).right,
        lessThanOrEqualTo(stop),
      );
    });

    testWidgets(
      'inks the credit in the off-white when the accent does not read on navy',
      (tester) async {
        // A brand's own navy: on the band's navy third it is a shape, not a
        // word.
        await _pump(
          tester,
          tournamentFixture(
            sponsorName: 'Nordwing',
            sponsorAccent: '#1f3a8a',
            sponsorSlug: 'nordwing',
          ),
        );

        final accent = sponsorAccent('#1f3a8a');

        expect(_textColor(tester, 'Sponsored'), isNot(accent));
        expect(_textColor(tester, 'Sponsored'), Palette.ink);
        expect(_textColor(tester, 'About the sponsor →'), Palette.ink);
        // The band itself is still the brand's.
        expect(
          (tester.widget<Container>(_band).decoration! as BoxDecoration)
              .gradient,
          isA<LinearGradient>().having(
            (g) => g.colors.first,
            'the accent',
            accent,
          ),
        );
      },
    );

    testWidgets('keeps the organizer credit in the body, without the trophy', (
      tester,
    ) async {
      await _pump(tester, tournamentFixture(sponsorName: 'Nordwing'));

      expect(find.text('by organizer'), findsOneWidget);
      expect(
        find.descendant(of: _band, matching: find.text('by organizer')),
        findsNothing,
      );
      // The band carries the logo; a trophy beside a one-line credit would be
      // an orphan.
      expect(find.byType(GlyphBadge), findsNothing);
    });
  });

  group('an unsponsored event', () {
    testWidgets('keeps the title in the body, no band, no logo', (
      tester,
    ) async {
      await _pump(tester, tournamentFixture());

      expect(_band, findsNothing);
      expect(find.byType(BrandLogo), findsNothing);
      expect(find.byType(GlyphBadge), findsOneWidget);
      expect(find.byType(Pill), findsNothing);
      expect(find.text('Friday Night Blitz'), findsOneWidget);
      expect(_textColor(tester, 'Friday Night Blitz'), AppText.h2.color);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  Tournament tournament, {
  double width = 1400,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TournamentHeroBlock(
                tournament: tournament,
                cta: const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}
