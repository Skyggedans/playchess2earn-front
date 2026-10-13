import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_list_block.dart';

import '../../support/pump_at.dart';

/// The sponsored group used to open with one generic line — a badge, the
/// funded note and a link to the sponsors index — whichever brands were in it.
/// It now opens with the brands themselves: one band per brand, in the
/// brand's accent, over that brand's rows.
final _now = DateTime.utc(2026, 8, 25, 3);

TournamentCard _card({
  required String id,
  required String name,
  required String sponsorName,
  String? sponsorSlug,
  String? sponsorAccent,
}) => TournamentCard(
  id: id,
  name: name,
  slug: id,
  visibility: .public,
  status: .scheduled,
  source: .community,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 0,
  startsAt: _now.add(const Duration(hours: 2)),
  endsAt: _now.add(const Duration(hours: 3)),
  durationMins: 60,
  playerCount: 12,
  maxPlayers: 100,
  prizeModel: .funded,
  entryFee: 0,
  prizePool: 500,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  serverNow: _now,
  sponsorName: sponsorName,
  sponsorSlug: sponsorSlug,
  sponsorAccent: sponsorAccent,
);

final _nordwingFriday = _card(
  id: 'nw-1',
  name: 'Friday Night Blitz',
  sponsorName: 'Nordwing',
  sponsorSlug: 'nordwing',
  sponsorAccent: '#c9d645',
);

final _nordwingSunday = _card(
  id: 'nw-2',
  name: 'Sunday Rapid',
  sponsorName: 'Nordwing',
  sponsorSlug: 'nordwing',
  sponsorAccent: '#c9d645',
);

/// A credit-only sponsor: a name on the event and no page of its own.
final _acme = _card(id: 'acme-1', name: 'Acme Open', sponsorName: 'Acme');

Future<void> _pump(
  WidgetTester tester,
  List<TournamentCard> items, {
  double width = 1440,
}) => pumpAtWidth(
  tester,
  width,
  SingleChildScrollView(
    child: ScheduleListBlock(items: items, onOpen: (_) {}),
  ),
  scope: (shell) => ProviderScope(child: shell),
);

/// The band's paint.
LinearGradient _gradientOf(WidgetTester tester, String wordmark) =>
    (tester
                    .widget<Container>(
                      find
                          .ancestor(
                            of: find.text(wordmark),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration)
            .gradient!
        as LinearGradient;

/// The band is the nearest tappable thing around the wordmark.
InkWell _bandOf(WidgetTester tester, String wordmark) => tester.widget<InkWell>(
  find.ancestor(of: find.text(wordmark), matching: find.byType(InkWell)).first,
);

void main() {
  testWidgets('one band per brand, in first-seen order, over its own rows', (
    tester,
  ) async {
    await _pump(tester, [_nordwingFriday, _acme, _nordwingSunday]);

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.text('ACME'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('NORDWING')).dy,
      lessThan(tester.getTopLeft(find.text('ACME')).dy),
    );
    // Nordwing's two rows both sit under its band, above Acme's.
    expect(
      tester.getTopLeft(find.text('Sunday Rapid')).dy,
      lessThan(tester.getTopLeft(find.text('ACME')).dy),
    );
  });

  testWidgets('the band counts the brand\'s events', (tester) async {
    await _pump(tester, [_nordwingFriday, _nordwingSunday]);

    expect(find.text('2 events'), findsOneWidget);
  });

  testWidgets('a single event is named on the band', (tester) async {
    await _pump(tester, [_acme]);

    // Band and row.
    expect(find.text('Acme Open'), findsNWidgets(2));
    expect(find.textContaining('event'), findsNothing);
  });

  testWidgets('the band links only a brand that has a page', (tester) async {
    await _pump(tester, [_nordwingFriday, _acme]);

    expect(_bandOf(tester, 'NORDWING').onTap, isNotNull);
    expect(_bandOf(tester, 'ACME').onTap, isNull);
    // The e2e test reaches a brand's page through its band.
    expect(find.byKey(E2eKeys.lobbyBrandBand('nordwing')), findsOneWidget);
  });

  testWidgets('the band is split on a desktop and solid when narrow', (
    tester,
  ) async {
    await _pump(tester, [_nordwingFriday]);

    expect(_gradientOf(tester, 'NORDWING').stops, [0, 0.63, 0.63]);
    expect(tester.takeException(), isNull);

    // Just under the band's threshold once the window is scaled and the card
    // has taken its padding. Not a 390 phone: there the row's own compact
    // body overflows on its second line, sponsored or not, and that is the
    // row's bug rather than the band's.
    await _pump(tester, [_nordwingFriday], width: 480);

    expect(_gradientOf(tester, 'NORDWING').stops, [0, 1, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long brand name gives way to the caption, not over it', (
    tester,
  ) async {
    // The backend allows a name of eighty characters; the band gets one line.
    // The name takes what it needs while it fits, and is cut when it does not
    // — the caption keeps its room either way.
    const wordmark = 'SCANDINAVIAN AIRLINE CONSORTIUM HOLDINGS';

    final wordy = [
      for (final (id, name) in [('wordy-1', 'Wordy Open'), ('wordy-2', 'Cup')])
        _card(
          id: id,
          name: name,
          sponsorName: 'Scandinavian Airline Consortium Holdings',
        ),
    ];

    for (final (width, isCut) in [(1440.0, false), (480.0, true)]) {
      await _pump(tester, wordy, width: width);

      expect(tester.takeException(), isNull, reason: 'at $width');
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(wordmark))
            .didExceedMaxLines,
        isCut,
        reason: 'at $width',
      );
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('2 events'))
            .didExceedMaxLines,
        isFalse,
        reason: 'at $width',
      );
      expect(
        tester.getRect(find.text('2 events')).left,
        greaterThan(tester.getRect(find.text(wordmark)).right),
        reason: 'at $width',
      );
    }
  });

  testWidgets('the generic sponsors header is gone', (tester) async {
    await _pump(tester, [_nordwingFriday]);

    expect(find.text('About the sponsors →'), findsNothing);
    expect(find.text('Guaranteed fund · money only'), findsNothing);
  });
}
