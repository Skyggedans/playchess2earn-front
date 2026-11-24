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
  bool isScreenCapable = true,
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
      isScreenCapable: isScreenCapable,
      onHowItWorks: onHowItWorks,
    ),
  ),
  scope: (shell) => ProviderScope(child: shell),
);

void main() {
  final cg = t.home.cg;

  testWidgets('the two choices say what each one means (EG-841)', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('No recording'), findsOneWidget);
    expect(find.text("A dispute can't be checked"), findsOneWidget);
    expect(find.text('Recorded'), findsOneWidget);
    expect(find.text('Camera, screen and microphone'), findsOneWidget);
  });

  testWidgets('the recorded choice carries no REC badge', (tester) async {
    await _pump(tester);

    // The badge drew the word upper-cased, `REC.`; the choice's own name says
    // it now.
    for (final badge in const ['REC', 'REC.']) {
      expect(find.text(badge), findsNothing);
    }
  });

  testWidgets('a device that cannot share a screen says camera and microphone, '
      'and the info mark says why', (tester) async {
    // A phone's browser has no screen to hand over, so a recorded game there
    // captures the camera and the microphone alone.
    await _pump(tester, isScreenCapable: false);

    expect(find.text('Camera and microphone'), findsOneWidget);
    expect(find.text('Camera, screen and microphone'), findsNothing);
    expect(find.byTooltip(cg.fairPlayInfoNoScreen), findsOneWidget);
  });

  testWidgets('the note on how a recording is kept shows under both choices', (
    tester,
  ) async {
    // Encrypted, thirty days, a moderator only on a complaint — what somebody
    // choosing between the two needs to know before they choose, not after.
    await _pump(tester, isRecordable: false);

    expect(find.textContaining(cg.fairPlayNote), findsOneWidget);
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
