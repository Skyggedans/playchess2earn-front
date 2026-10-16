import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_event_row.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/sponsor_event_row.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(WidgetTester tester, Widget row, {double width = 1400}) {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  return tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: row),
      ),
    ),
  );
}

Finder get _chip => find.byKey(E2eKeys.eventClassChip('tourney000001'));

/// A brand's event rows say what kind of event each one is, so a brand sees at
/// a glance which of its tournaments are for juniors.
void main() {
  for (final width in [1400.0, 360.0]) {
    for (final (eventClass, label) in [
      (EventClass.casual, 'Casual'),
      (EventClass.rated, 'Rated'),
      (EventClass.youth, 'Youth'),
    ]) {
      testWidgets('a ${width.toInt()}px public row of a $label event says '
          '$label', (tester) async {
        await _pump(
          tester,
          SponsorEventRow(
            event: sponsorEventFixture().copyWith(eventClass: eventClass),
            tone: .past,
            onTap: () {},
          ),
          width: width,
        );

        expect(
          find.descendant(of: _chip, matching: find.text(label)),
          findsOneWidget,
        );
      });
    }
  }

  testWidgets('a row from a server that sends no class draws no chip', (
    tester,
  ) async {
    await _pump(
      tester,
      SponsorEventRow(event: sponsorEventFixture(), tone: .past, onTap: () {}),
    );

    expect(_chip, findsNothing);
  });

  testWidgets('the campaign page row of a youth event says Youth', (
    tester,
  ) async {
    await _pump(
      tester,
      CampaignEventRow(
        event: SponsorCampaignEvent(
          tournamentId: 'tourney000001',
          boost: 0,
          tournament: sponsorEventFixture().copyWith(
            eventClass: EventClass.youth,
          ),
        ),
        onOpen: () {},
      ),
    );

    expect(
      find.descendant(of: _chip, matching: find.text('Youth')),
      findsOneWidget,
    );
  });
}
