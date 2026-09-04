import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

import '../../support/pump_at.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool isRecordable = true,
  double stake = 0,
  VoidCallback? onHowItWorks,
}) => pumpAtWidth(
  tester,
  600,
  SingleChildScrollView(
    child: FairPlaySection(
      game: Game.defaults().copyWith(
        recordable: isRecordable,
        bet: Money.fromNum(stake, isoCode: 'USDT'),
      ),
      onGameUpdated: (_) {},
      onHowItWorks: onHowItWorks,
    ),
  ),
  scope: (shell) => ProviderScope(child: shell),
);

void main() {
  final cg = t.home.cg;

  testWidgets('a recorded game says what it captures, in glyphs', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
  });

  testWidgets('it does not promise a capture the app cannot make', (
    tester,
  ) async {
    // The mockup draws a third glyph for screen capture. Nothing in this client
    // captures a screen, so drawing it would be a promise, not a label.
    await _pump(tester);

    expect(find.byIcon(Icons.desktop_windows_outlined), findsNothing);
    expect(find.byIcon(Icons.screen_share_outlined), findsNothing);
  });

  testWidgets('the glyphs belong to the recorded option, not the other', (
    tester,
  ) async {
    // Both options are on screen when nothing is staked; only one of them
    // records, and only it carries the caps.
    await _pump(tester, isRecordable: false);

    expect(find.text(cg.fpOffSub), findsOneWidget);
    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
  });

  testWidgets('the note offers a way to read about it', (tester) async {
    await _pump(tester, onHowItWorks: () {});

    expect(find.textContaining(cg.fairPlayHowItWorks), findsOneWidget);
  });

  testWidgets('and does not, where there is nothing to open', (tester) async {
    // The challenge dialog embeds this form with nowhere to scroll to.
    await _pump(tester);

    expect(find.textContaining(cg.fairPlayHowItWorks), findsNothing);
    expect(find.textContaining(cg.fairPlayNote), findsOneWidget);
  });
}
