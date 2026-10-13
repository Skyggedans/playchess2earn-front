import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/sponsor_event_row.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  SponsorEvent event, {
  SponsorEventTone tone = .past,
  double width = 1400,
}) async {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: SponsorEventRow(event: event, tone: tone, onTap: () {}),
        ),
      ),
    ),
  );
}

SponsorEvent _live(Duration left) => sponsorEventFixture(
  name: 'Scandinavian Defence Rapid',
  winnerNickname: null,
).copyWith(endsAt: DateTime.now().add(left));

void main() {
  testWidgets('a past event shows its winner\'s face beside the name', (
    tester,
  ) async {
    await _pump(
      tester,
      sponsorEventFixture().copyWith(
        winnerAvatarUrl: 'https://cdn.example.com/w.png',
      ),
    );

    expect(find.text('won by dr_caro_kann'), findsOneWidget);
    expect(
      tester.widget<UserAvatar>(find.byType(UserAvatar)).avatarUrl,
      'https://cdn.example.com/w.png',
    );
  });

  testWidgets('a pool is grouped by thousands', (tester) async {
    await _pump(tester, sponsorEventFixture(pool: 1500, players: 1240));

    expect(find.text('1,500'), findsOneWidget);
    expect(find.text('1,240 players'), findsOneWidget);
  });

  testWidgets('a live arena says how long it has left', (tester) async {
    await _pump(
      tester,
      _live(const Duration(minutes: 23, seconds: 30)),
      tone: .live,
    );

    expect(find.text('ends in 24 min'), findsOneWidget);
  });

  testWidgets('a live arena past its end says it is ending', (tester) async {
    // Settling takes a few seconds after the clock runs out; until the next
    // refresh the row must not claim time it does not have.
    await _pump(tester, _live(const Duration(minutes: -1)), tone: .live);

    expect(find.text('ending now'), findsOneWidget);
  });

  testWidgets('a live arena from an older server falls back to its start', (
    tester,
  ) async {
    await _pump(tester, sponsorEventFixture(winnerNickname: null), tone: .live);

    expect(find.textContaining('ends in'), findsNothing);
    expect(find.textContaining('May 31'), findsOneWidget);
  });

  testWidgets('a phone keeps the winner and the players on a second line', (
    tester,
  ) async {
    await _pump(tester, sponsorEventFixture(), width: 420);

    expect(find.text('won by dr_caro_kann'), findsOneWidget);
    expect(find.text('743 players'), findsOneWidget);
    expect(find.byType(UserAvatar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone keeps a live arena\'s time left too', (tester) async {
    await _pump(
      tester,
      _live(const Duration(minutes: 5)),
      tone: .live,
      width: 420,
    );

    expect(find.text('ends in 5 min'), findsOneWidget);
  });
}
