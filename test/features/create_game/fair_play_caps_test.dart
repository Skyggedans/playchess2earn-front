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

  testWidgets('Full shows camera, screen and microphone in that order', (
    tester,
  ) async {
    await _pump(tester);

    final camera = find.byIcon(Icons.videocam_outlined);
    final screen = find.byIcon(Icons.desktop_windows_outlined);
    final microphone = find.byIcon(Icons.mic_none_rounded);

    expect(camera, findsOneWidget);
    expect(screen, findsOneWidget);
    expect(microphone, findsOneWidget);
    expect(tester.getCenter(camera).dx, lessThan(tester.getCenter(screen).dx));
    expect(
      tester.getCenter(screen).dx,
      lessThan(tester.getCenter(microphone).dx),
    );
  });

  testWidgets("Full's glyphs stay inside the option on a phone", (
    tester,
  ) async {
    // Full shares its row with Off at every stake. 261 is the form's width on
    // a 390 phone, and the placeholder test face runs about twice as wide as
    // the product's, so the glyphs get less room here than they ever do in
    // the app: they must shrink into it, never run under the REC badge.
    await pumpAtArea(
      tester,
      261,
      FairPlaySection(
        game: Game.defaults().copyWith(
          recordable: true,
          bet: Money.fromNum(10, isoCode: 'USDT'),
        ),
        onGameUpdated: (_) {},
        isScreenCapable: true,
      ),
      scope: (shell) => ProviderScope(child: shell),
    );

    final badge = tester.getRect(find.text(cg.rec.toUpperCase()));

    for (final icon in [
      Icons.videocam_outlined,
      Icons.desktop_windows_outlined,
      Icons.mic_none_rounded,
    ]) {
      final glyph = tester.getRect(find.byIcon(icon));

      expect(glyph.width, greaterThan(0));
      expect(glyph.right, lessThanOrEqualTo(badge.left));
    }
  });

  testWidgets('a device that cannot share a screen shows two glyphs and says '
      'why', (tester) async {
    // A phone's browser has no screen to hand over, so Full there records the
    // camera and the microphone, and the info mark says so.
    await _pump(tester, isScreenCapable: false);

    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
    expect(find.byIcon(Icons.desktop_windows_outlined), findsNothing);
    expect(find.byTooltip(cg.fairPlayInfoNoScreen), findsOneWidget);
  });

  testWidgets('the glyphs belong to the recorded option, not the other', (
    tester,
  ) async {
    // Both options are always on screen; only one of them records, and only
    // it carries the caps.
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
