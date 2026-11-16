import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/day_timeline_block.dart';

final _now = DateTime(2026, 11, 16, 9, 30);

TournamentCard _card({
  String id = 'arena-1',
  List<double> prizes = const [],
  String? sponsorName,
}) => TournamentCard(
  id: id,
  name: 'Morning Blitz',
  slug: id,
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 2000,
  startsAt: _now.add(const Duration(minutes: 30)),
  endsAt: _now.add(const Duration(minutes: 120)),
  durationMins: 90,
  playerCount: 12,
  maxPlayers: 450,
  prizeModel: .free,
  entryFee: 0,
  prizePool: prizes.fold(0, (sum, it) => sum + it),
  prizes: prizes,
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  serverNow: _now,
  sponsorName: sponsorName,
  sponsorAccent: sponsorName == null ? null : '#3BA7FF',
);

/// The day view's blocks, as the mockup draws them (lobby-bits.jsx): the
/// podium's three amounts under the time control, and a sponsored block
/// signed by its brand.
void main() {
  testWidgets('a block names its first three prize places', (tester) async {
    await _pump(tester, [
      _card(prizes: const [50, 30, 20, 10]),
    ]);

    expect(find.text('1st'), findsOneWidget);
    expect(find.text('2nd'), findsOneWidget);
    expect(find.text('3rd'), findsOneWidget);
    // The podium is three places; the fourth is behind the tap.
    expect(find.text('4th'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a block without places shows no podium', (tester) async {
    await _pump(tester, [_card()]);

    expect(find.text('1st'), findsNothing);
  });

  testWidgets('a sponsored block carries the brand and the Sponsored tag', (
    tester,
  ) async {
    await _pump(tester, [
      _card(prizes: const [50, 30, 20], sponsorName: 'Nordwing'),
    ]);

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.text('Sponsored'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Inside the block, not drawn across its edge.
    final block = tester.getRect(
      find
          .ancestor(of: find.text('NORDWING'), matching: find.byType(InkWell))
          .first,
    );

    final tag = tester.getRect(find.text('Sponsored'));

    expect(tag.bottom, lessThanOrEqualTo(block.bottom));
    expect(tag.right, lessThanOrEqualTo(block.right));
  });
}

Future<void> _pump(WidgetTester tester, List<TournamentCard> items) async {
  tester.view.physicalSize = const Size(1400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: DayTimelineBlock(
              items: items,
              onOpen: (_) {},
              serverNow: _now,
            ),
          ),
        ),
      ),
    ),
  );
}
