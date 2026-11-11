import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/quick_match_card.dart';

import '../../support/pump_at.dart';

/// The card's only real job is the count and the button.
void main() {
  Future<void> pumpCard(WidgetTester tester, {int online = 308096}) =>
      pumpAtWidth(
        tester,
        400,
        const QuickMatchCard(),
        scope: (shell) => ProviderScope(
          overrides: [
            playersStatsProvider.overrideWith(
              (ref) async => PlayersStats(total: 1308096, online: online),
            ),
          ],
          child: shell,
        ),
        // The card reads no width: this is room to render in, not a device.
        isScaled: false,
      );

  testWidgets('the copy is the design copy', (tester) async {
    await pumpCard(tester);

    expect(find.text('Find an opponent now'), findsOneWidget);
    expect(find.text('Quick match'), findsOneWidget);
  });

  testWidgets('the online count comes from the hero stats', (tester) async {
    await pumpCard(tester, online: 308096);

    expect(find.text('308,096 players online right now'), findsOneWidget);
  });

  testWidgets('the count reads zero rather than blank before it loads', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      400,
      const QuickMatchCard(),
      scope: (shell) => ProviderScope(
        overrides: [
          // Never completes, so the card is asked to render while it does not
          // yet know the number.
          playersStatsProvider.overrideWith(
            (ref) => Completer<PlayersStats>().future,
          ),
        ],
        child: shell,
      ),
      // Room to render in, not a device — as above.
      isScaled: false,
    );

    expect(find.text('0 players online right now'), findsOneWidget);
  });

  testWidgets('the call to action is a button, not a link', (tester) async {
    await pumpCard(tester);

    expect(find.byType(GoldButton), findsOneWidget);
  });

  testWidgets('one player online is one player, not "1 players"', (
    tester,
  ) async {
    await pumpCard(tester, online: 1);

    expect(find.text('1 player online right now'), findsOneWidget);
  });
}
