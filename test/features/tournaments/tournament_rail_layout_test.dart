import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_rail_layout.dart';

/// The rail stacks the missions card, the sponsor card and the media consent
/// above the chat. Together they are taller than a 900 px window leaves, and
/// the chat must not be the part that pays for it.
void main() {
  const chat = Key('chat');
  const consent = Key('consent');

  Future<void> pump(WidgetTester tester, {required double cardsHeight}) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: .topRight,
            child: SizedBox(
              width: 320,
              height: 900 - 48,
              child: TournamentRailLayout(
                cards: [
                  SizedBox(height: cardsHeight / 3),
                  SizedBox(height: cardsHeight / 3),
                  SizedBox(key: consent, height: cardsHeight / 3),
                ],
                chat: const SizedBox.expand(key: chat),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('three tall cards do not overflow a 900 px window', (
    tester,
  ) async {
    await pump(tester, cardsHeight: 900);

    expect(tester.takeException(), isNull);
  });

  testWidgets('the chat keeps a usable minimum height under tall cards', (
    tester,
  ) async {
    await pump(tester, cardsHeight: 900);

    expect(
      tester.getSize(find.byKey(chat)).height,
      greaterThanOrEqualTo(TournamentRailLayout.minChatHeight),
    );
  });

  testWidgets('the cards scroll, so the last one can still be reached', (
    tester,
  ) async {
    await pump(tester, cardsHeight: 900);

    await tester.scrollUntilVisible(
      find.byKey(consent),
      100,
      scrollable: find.byType(Scrollable),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('short cards leave the chat the rest of the rail', (
    tester,
  ) async {
    await pump(tester, cardsHeight: 150);

    expect(tester.getSize(find.byKey(chat)).height, 852 - 150 - 12);
  });
}
