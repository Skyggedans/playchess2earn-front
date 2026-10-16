import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/tournament_sponsor_block.dart';

import '../sponsor/sponsor_fakes.dart';

/// The brand's card in the tournament rail.
///
/// The card exists to sell one thing honestly: a brand that paid gets a
/// surface and a way through to its page, and a brand the organizer merely
/// thanked gets the surface and no link. Blurring the two would put a
/// nowhere-link on a page a brand is being charged for.
void main() {
  testWidgets('a funding brand gets its wordmark, its money and its link', (
    tester,
  ) async {
    await _pump(
      tester,
      _tournament(sponsorSlug: 'nordwing', sponsorBoost: 500),
    );

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.textContaining('Adds'), findsOneWidget);
    expect(find.text('About the sponsor →'), findsOneWidget);
  });

  testWidgets('a credited brand gets the card and no link', (tester) async {
    // No account here means no page to link to, and a link leading nowhere
    // would say the organizer bought something they did not.
    await _pump(tester, _tournament());

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.textContaining('no prize money'), findsOneWidget);
    expect(find.text('About the sponsor →'), findsNothing);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets(
    'a brand with a story tells it under the wordmark, in two lines',
    (tester) async {
      // The storyboard's card has two lines of the brand's own text; a long
      // story is cut rather than allowed to push the money line off the card.
      const about =
          'Nordic routes, chess on board. Every seat on every flight comes '
          'with a board, a clock and an opponent who has read the same book.';

      await _pump(
        tester,
        _tournament(
          sponsorSlug: 'nordwing',
          sponsorBoost: 500,
          sponsorAbout: about,
        ),
      );

      final blurb = find.text(about);

      expect(blurb, findsOneWidget);
      expect(tester.widget<Text>(blurb).maxLines, 2);
      expect(
        tester.getTopLeft(blurb).dy,
        greaterThan(tester.getBottomLeft(find.text('NORDWING')).dy),
      );
      expect(
        tester.getTopLeft(blurb).dy,
        lessThan(tester.getTopLeft(find.textContaining('Adds')).dy),
      );
    },
  );

  testWidgets('a brand that wrote nothing gets no empty line', (tester) async {
    await _pump(tester, _tournament(sponsorSlug: 'nordwing'));

    expect(
      find.byWidgetPredicate((w) => w is Text && w.maxLines == 2),
      findsNothing,
    );
  });

  testWidgets('an unsponsored tournament draws nothing at all', (tester) async {
    await _pump(tester, _tournament(sponsorName: null));

    expect(find.byType(SurfaceCard), findsNothing);
    expect(find.text('OFFICIAL SPONSOR'), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, Tournament tournament) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith(
          (ref) => FakeSponsorRepository(),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: TournamentSponsorBlock(tournament: tournament)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Tournament _tournament({
  String? sponsorName = 'Nordwing',
  String? sponsorSlug,
  String? sponsorAbout,
  double sponsorBoost = 0,
}) {
  final now = DateTime.utc(2026, 8, 23, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: .public,
    status: .scheduled,
    source: .community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: .classic,
    speed: .blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
    durationMins: 60,
    playerCount: 12,
    maxPlayers: 100,
    minPlayers: 2,
    boardsLive: 0,
    isRated: true,
    allowsVoice: true,
    recordingMode: .off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    sponsorName: sponsorName,
    sponsorAccent: '#c9d645',
    sponsorSlug: sponsorSlug,
    sponsorAbout: sponsorAbout,
    prize: TournamentPrizePool(
      model: .free,
      pool: sponsorBoost,
      entryFee: 0,
      rakeBps: 1200,
      places: const [],
      sponsorBoost: sponsorBoost,
      isEscrowed: sponsorBoost > 0,
      isPaidOut: false,
    ),
    serverNow: now,
  );
}
