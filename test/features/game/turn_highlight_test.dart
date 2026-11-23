import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/turn_banner.dart';

import '../../support/bundled_fonts.dart';
import 'support/game_page_harness.dart';

final _l10n = AppLocale.en.buildSync().game;

/// The window widths the owner checks the page at, under the app's zoom.
const _windows = [1440.0, 1140.0, 900.0, 600.0, 390.0];

const _phone = 390.0;

/// A window wide enough for the one-row header with its two plates.
const _wide = 1440.0;

final _you = harnessWhite.nickname;
final _them = harnessBlack.nickname;

/// A live game nobody records, so no camera tile reaches for a room.
GameState _live({
  GameSide? ownSide = .white,
  GameSide currentSide = .white,
  bool isSpectator = false,
}) => harnessGame(
  isRecordable: false,
  ownSide: ownSide,
  currentSide: currentSide,
  isSpectator: isSpectator,
);

Future<void> _pump(
  WidgetTester tester,
  double width,
  GameState state, {
  bool isScaled = true,
  Stream<GameState>? states,
  bool isStacked = false,
}) async {
  await pumpGamePage(
    tester,
    width: width,
    state: state,
    isScaled: isScaled,
    states: states,
    overrides: [if (isStacked) stackedLayout],
  );

  // The board is fitted on the frame after it was first measured.
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

Finder _strip(String nickname) => find.byKey(E2eKeys.gameTurnStrip(nickname));

Finder _clock(String nickname) => find.byKey(E2eKeys.gameTurnClock(nickname));

/// How strongly [nickname]'s strip is tinted gold, as now drawn: 0 untinted.
double _tint(WidgetTester tester, String nickname) {
  final tint = find.descendant(
    of: _strip(nickname),
    matching: find.byKey(E2eKeys.gameTurnTint),
  );

  final decoration =
      tester.widget<DecoratedBox>(tint.first).decoration as BoxDecoration;

  return decoration.color?.a ?? 0;
}

/// The least gold a lit strip carries: a tint read across a room, not a
/// hairline.
const _litTint = 0.2;

/// The fill of [nickname]'s clock plate, as now drawn.
Color? _clockFill(WidgetTester tester, String nickname) {
  final box = find.descendant(
    of: _clock(nickname),
    matching: find.byType(DecoratedBox),
  );

  return (tester.widget<DecoratedBox>(box.first).decoration as BoxDecoration)
      .color;
}

/// The colour [nickname]'s clock draws [time] in, as painted.
Color? _clockDigits(WidgetTester tester, String nickname, String time) {
  final digits = find.descendant(
    of: _clock(nickname),
    matching: find.text(time),
  );

  return tester.renderObject<RenderParagraph>(digits).text.style?.color;
}

/// Whether anything between [finder] and the strip around it fades it.
bool _isDimmed(WidgetTester tester, String nickname, Finder finder) => tester
    .widgetList<AnimatedOpacity>(
      find.ancestor(
        of: find.descendant(of: _strip(nickname), matching: finder),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .any((fade) => fade.opacity < 1);

/// The board glow at [key]'s edge, 0 where none is drawn.
double _glow(WidgetTester tester, Key key) {
  final glow = find.byKey(key);

  if (glow.evaluate().isEmpty) return 0;

  return tester.widget<AnimatedOpacity>(glow).opacity;
}

void _expectLit(WidgetTester tester, {required String lit}) {
  final waiting = lit == _you ? _them : _you;

  expect(_tint(tester, lit), greaterThan(_litTint), reason: 'lit $lit');
  expect(_tint(tester, waiting), 0, reason: 'waiting $waiting');
  expect(_isDimmed(tester, lit, find.text(lit)), isFalse);
  expect(_isDimmed(tester, waiting, find.text(waiting)), isTrue);
}

void main() {
  setUpAll(loadBundledFonts);

  group('around the board on a phone', () {
    testWidgets('your own move lights your strip under the board, says Your '
        'move in it, dims the opponent and glows on the bottom edge', (
      tester,
    ) async {
      await _pump(tester, _phone, _live());

      _expectLit(tester, lit: _you);

      expect(
        find.descendant(
          of: _strip(_you),
          matching: find.text(_l10n.infoBar.yourMove),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _strip(_you), matching: find.byType(PulsingDot)),
        findsOneWidget,
      );
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 1);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 0);
    });

    testWidgets("the opponent's move lights their strip above the board, "
        'says Thinking… in it and glows on the top edge', (tester) async {
      await _pump(tester, _phone, _live(currentSide: .black));

      _expectLit(tester, lit: _them);

      expect(
        find.descendant(
          of: _strip(_them),
          matching: find.text(_l10n.infoBar.thinking),
        ),
        findsOneWidget,
      );
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 1);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 0);
    });

    testWidgets('playing black, your move lights the strip under the board '
        'and the bottom edge', (tester) async {
      await _pump(tester, _phone, _live(ownSide: .black, currentSide: .black));

      _expectLit(tester, lit: _them);

      expect(
        find.descendant(
          of: _strip(_them),
          matching: find.text(_l10n.infoBar.yourMove),
        ),
        findsOneWidget,
      );
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 1);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 0);
    });

    testWidgets('a spectator sees the side to move lit, told it is to move, '
        'and the glow on its edge', (tester) async {
      await _pump(
        tester,
        _phone,
        _live(ownSide: null, isSpectator: true, currentSide: .black),
      );

      _expectLit(tester, lit: _them);

      expect(
        find.descendant(
          of: _strip(_them),
          matching: find.text(_l10n.infoBar.toMove),
        ),
        findsOneWidget,
      );
      expect(find.text(_l10n.infoBar.yourMove), findsNothing);
      expect(find.text(_l10n.infoBar.thinking), findsNothing);
      // A spectator's board has white at the bottom.
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 1);
    });

    testWidgets('the pill under the board is gone: whose move it is is said '
        'in the strip', (tester) async {
      await _pump(tester, _phone, _live(currentSide: .black));

      expect(
        find.descendant(
          of: find.byType(TurnBanner),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      expect(
        find.text(_l10n.turnBanner.thinking(nickname: _them)),
        findsNothing,
      );
    });
  });

  group('the clocks', () {
    testWidgets('the side to move has its clock filled gold with navy digits, '
        'the waiting one outlined and grey', (tester) async {
      await _pump(tester, _phone, _live());

      expect(_clockFill(tester, _you), Palette.yellow);
      expect(_clockDigits(tester, _you, '05:00'), Palette.navy1);
      expect(_clockFill(tester, _them), isNot(Palette.yellow));
      expect(_clockDigits(tester, _them, '05:00'), Palette.inkDim);
    });

    testWidgets('low time wins over the turn: the running clock fills red, '
        'and is never dimmed with its strip', (tester) async {
      await _pump(
        tester,
        _phone,
        _live().copyWith(whitePlayerTime: const Duration(seconds: 30)),
      );

      expect(_clockFill(tester, _you), Palette.red);
      expect(_clockDigits(tester, _you, '00:30'), Palette.navy1);
    });

    testWidgets("the waiting side's low time stays red and undimmed", (
      tester,
    ) async {
      await _pump(
        tester,
        _phone,
        _live().copyWith(blackPlayerTime: const Duration(seconds: 30)),
      );

      expect(_clockDigits(tester, _them, '00:30'), Palette.red);
      expect(_clockFill(tester, _them), isNot(Palette.red));
      expect(_isDimmed(tester, _them, find.text('00:30')), isFalse);
    });

    testWidgets('the wide header fills the gold clock the same way', (
      tester,
    ) async {
      await _pump(tester, _wide, _live(currentSide: .black));

      expect(_clockFill(tester, _them), Palette.yellow);
      expect(_clockDigits(tester, _them, '05:00'), Palette.navy1);
      expect(_clockFill(tester, _you), isNot(Palette.yellow));
    });
  });

  group('every layout of a live game', () {
    testWidgets('the stacked header lights the plate of the side to move', (
      tester,
    ) async {
      await _pump(
        tester,
        tabletWidth,
        _live(currentSide: .black),
        isScaled: false,
        isStacked: true,
      );

      _expectLit(tester, lit: _them);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 1);
    });

    testWidgets("the wide header's one-row plates light the side to move", (
      tester,
    ) async {
      await _pump(tester, _wide, _live());

      _expectLit(tester, lit: _you);
      expect(
        find.descendant(
          of: _strip(_you),
          matching: find.text(_l10n.infoBar.yourMove),
        ),
        findsOneWidget,
      );
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 1);
    });

    for (final width in _windows) {
      for (final (name, state) in [
        ('your move', _live()),
        ("the opponent's move", _live(currentSide: .black)),
        ('a spectator', _live(ownSide: null, isSpectator: true)),
      ]) {
        testWidgets('at a $width window $name overflows nothing and keeps the '
            'strips inside the window', (tester) async {
          await _pump(tester, width, state);

          expect(tester.takeException(), isNull);

          for (final nickname in [_you, _them]) {
            final rect = tester.getRect(_strip(nickname));

            expect(rect.left, greaterThanOrEqualTo(-0.5), reason: nickname);
            expect(rect.right, lessThanOrEqualTo(width + 0.5));
          }

          _expectLit(tester, lit: state.currentSide == .white ? _you : _them);
        });
      }
    }

    testWidgets('a finished game lights nobody and glows nowhere', (
      tester,
    ) async {
      await _pump(
        tester,
        _phone,
        harnessGame(isRecordable: false, status: .resigned),
      );

      for (final nickname in [_you, _them]) {
        if (_strip(nickname).evaluate().isNotEmpty) {
          expect(_tint(tester, nickname), 0);
        }
      }

      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 0);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 0);
      expect(find.text(_l10n.infoBar.yourMove), findsNothing);
    });
  });

  group('when the turn passes', () {
    testWidgets('the colour moves across: one strip fades out as the other '
        'fades in, and the board glow switches edges', (tester) async {
      final moves = StreamController<GameState>();

      addTearDown(moves.close);

      await _pump(tester, _phone, _live(), states: moves.stream);

      _expectLit(tester, lit: _you);

      final full = _tint(tester, _you);

      moves.add(_live(currentSide: .black));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));

      final incoming = _tint(tester, _them);

      // Both mid-way, neither settled: the eye follows the colour across.
      expect(incoming, inExclusiveRange(0, full), reason: 'fading in');
      expect(_tint(tester, _you), inExclusiveRange(0, full), reason: 'out');

      await tester.pump(const Duration(milliseconds: 400));

      _expectLit(tester, lit: _them);
      expect(_tint(tester, _them), full);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 1);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowBottom), 0);
    });

    testWidgets('with reduced motion the switch is immediate and the dot '
        'does not pulse', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);

      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final moves = StreamController<GameState>();

      addTearDown(moves.close);

      await _pump(tester, _phone, _live(), states: moves.stream);

      expect(
        find.descendant(
          of: find.byType(PulsingDot),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );

      final lit = _tint(tester, _you);

      moves.add(_live(currentSide: .black));
      await tester.pump();
      await tester.pump();

      expect(_tint(tester, _them), lit);
      expect(_tint(tester, _you), 0);
      expect(_glow(tester, E2eKeys.gameBoardTurnGlowTop), 1);
    });

    testWidgets('with motion on, the dot pulses', (tester) async {
      await _pump(tester, _phone, _live());

      expect(
        find.descendant(
          of: find.byType(PulsingDot),
          matching: find.byType(FadeTransition),
        ),
        findsWidgets,
      );
    });
  });
}
