import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

import '../../support/pump_at.dart';

/// The format step's time-control presets, grouped by speed.
///
/// The design frame groups them "bullet to classical" under a heading per
/// bucket. A flat row of six chips — what the wizard used to draw — makes a
/// 30+20 organizer scan a list for the one chip that is theirs; a heading in
/// the bucket's schedule tone lets them go straight to it.
void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  TournamentDraft draft() => container.read(tournamentCreateControllerProvider);

  Future<void> pump(WidgetTester tester, {double width = 900}) => pumpAtWidth(
    tester,
    width,
    const SingleChildScrollView(child: WizardFormatStep()),
    scope: (shell) =>
        UncontrolledProviderScope(container: container, child: shell),
  );

  double topOf(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  Color? colorOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

  testWidgets('the four speed headings come bullet to classical', (
    tester,
  ) async {
    await pump(tester);

    final labels = [
      t.game.gameRating.bullet,
      t.game.gameRating.blitz,
      t.game.gameRating.rapid,
      t.home.speed.classical,
    ];

    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
    }

    final tops = labels.map((label) => topOf(tester, label)).toList();

    expect(tops, orderedEquals(tops.toList()..sort()));
  });

  testWidgets('3+0 sits under Blitz, not in a flat row', (tester) async {
    await pump(tester);

    final blitz = find.byKey(const ValueKey(GameSpeedClass.blitz));

    expect(
      find.descendant(of: blitz, matching: find.text('3+0')),
      findsOneWidget,
    );

    // And nowhere else: the design's headline chip belongs to one bucket.
    expect(find.text('3+0'), findsOneWidget);
    expect(
      topOf(tester, t.game.gameRating.blitz),
      lessThan(topOf(tester, '3+0')),
    );
    expect(
      topOf(tester, '3+0'),
      lessThan(topOf(tester, t.game.gameRating.rapid)),
    );
  });

  testWidgets('every preset is a chip, and the default one is lit', (
    tester,
  ) async {
    await pump(tester);

    const labels = [
      '1+0',
      '2+1',
      '3+0',
      '3+2',
      '5+0',
      '10+0',
      '15+10',
      '30+0',
      '30+20',
    ];

    for (final label in labels) {
      expect(
        find.widgetWithText(AppFilterChip, label),
        findsOneWidget,
        reason: '$label is missing',
      );
    }

    // The draft opens on 3+0, the frame's lit chip.
    expect(colorOf(tester, '3+0'), Palette.yellow);
    expect(colorOf(tester, '1+0'), Palette.inkDim);
  });

  testWidgets('tapping 30+20 writes the classical control to the draft', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.widgetWithText(AppFilterChip, '30+20'));
    await tester.pump();

    expect(draft().timeBaseMs, 1800000);
    expect(draft().timeIncrementMs, 20000);
    expect(draft().timeLimit, GameTimeLimit.limited);
  });

  testWidgets('on a phone the badge drops under the fields, nothing is cut', (
    tester,
  ) async {
    // The ∞ box, two steppers and the badge need about 460px; a 390 phone
    // hands the step under 300 once scaled. The header wraps instead of
    // running off the edge — and the badge lands on its own line, below.
    await pump(tester, width: 390);

    final badge = t.game.gameRating.blitz.toUpperCase();

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text(badge)).dy,
      greaterThan(
        tester.getBottomLeft(find.text(t.tournaments.wizard.format.minutes)).dy,
      ),
    );
  });

  testWidgets('the live badge and the heading paint a speed in one tone', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.widgetWithText(AppFilterChip, '30+20'));
    await tester.pump();

    // The badge beside the steppers now reads CLASSICAL. The Classical heading
    // a few pixels below is the same speed, so it must be the same colour —
    // the schedule's, not the in-game palette the badge defaults to.
    final badge = colorOf(tester, t.home.speed.classical.toUpperCase());

    expect(badge, speedTone(.classical));
    expect(badge, colorOf(tester, t.home.speed.classical));
  });
}
