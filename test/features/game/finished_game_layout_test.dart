import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/bundled_fonts.dart';
import 'support/game_page_harness.dart';

final _l10n = AppLocale.en.buildSync().game;

/// The window widths the owner checks the page at, from a maximised laptop
/// down to a phone. Pumped under the app's `GlobalUiScale`, so each is the
/// width a browser reports, not the logical space the page lays out in.
const _windows = [1440.0, 1140.0, 900.0, 600.0, 390.0];

/// The two that lay the page out as one board beside one rail — the band
/// where the header used to stack into five rows.
const _midWindows = [1140.0, 900.0];

const double _windowHeight = 1400;

/// The whole page at window [width], over [state] — a finished game seen by
/// the white player unless it says otherwise, nobody recording it.
Future<void> _pump(
  WidgetTester tester,
  double width, {
  GameState? state,
  bool isPopupClosed = true,
  Room? room,
}) async {
  await pumpGamePage(
    tester,
    width: width,
    height: _windowHeight,
    isScaled: true,
    room: room,
    state: state ?? harnessGame(isRecordable: false, status: .resigned),
    overrides: [
      walletBalanceProvider.overrideWith(
        (ref) async =>
            WalletBalance(availableUsd: 1000, pendingUsd: 0, currency: 'USD'),
      ),
      isMoneyPlayBlockedProvider.overrideWithValue(false),
    ],
  );

  if (isPopupClosed) {
    ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    ).read(resultPopupDismissedProvider(harnessGameId).notifier).dismiss();
  }

  // The board is fitted on the frame after it was first measured.
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

/// [finder]'s size in the page's own logical pixels: `getRect` is window
/// pixels, already scaled by the app's zoom.
Size _logicalSize(WidgetTester tester, Finder finder) => tester.getSize(finder);

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder _inBar(Finder finder) =>
    find.descendant(of: find.byType(InfoBarBlock), matching: finder);

Finder _seat(String nickname) => find.byKey(E2eKeys.gameSeat(nickname));

/// The card the board and the players around it sit on: a bordered panel
/// drawn on the page's panel surface, with the board inside it.
Finder _boardCard() => find.ancestor(
  of: find.byType(BoardBlock),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).border != null &&
        (widget.decoration! as BoxDecoration).color == Palette.navy2,
  ),
);

/// The colour a seat's clock draws its time in, as painted.
Color? _clockColor(WidgetTester tester, String nickname) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: _seat(nickname), matching: find.text('05:00')),
    )
    .text
    .style
    ?.color;

void main() {
  // Real type rather than the placeholder face, whose digits run nearly twice
  // as wide: these are width budgets, and the clocks are digits.
  setUpAll(loadBundledFonts);

  for (final width in _windows) {
    testWidgets('at a $width window the finished game fits it, the board '
        'and the header inside the window and the board a real size', (
      tester,
    ) async {
      await _pump(tester, width);

      expect(tester.takeException(), isNull);

      for (final finder in [
        find.byType(InfoBarBlock),
        find.byType(BoardBlock),
        find.byType(AnalysisBlock),
      ]) {
        final rect = _rect(tester, finder);

        expect(rect.left, greaterThanOrEqualTo(0), reason: '$finder');
        expect(rect.right, lessThanOrEqualTo(width + 0.5), reason: '$finder');
      }

      expect(
        _logicalSize(tester, find.byType(BoardBlock)).width,
        greaterThanOrEqualTo(240),
      );
    });
  }

  for (final width in [1440.0, ..._midWindows]) {
    testWidgets('at a $width window the header takes two rows at most', (
      tester,
    ) async {
      await _pump(tester, width);

      // One row is about fifty logical pixels; the five the mid widths used to
      // stack came to about 275.
      expect(
        _logicalSize(tester, find.byType(InfoBarBlock)).height,
        lessThanOrEqualTo(120),
      );
    });
  }

  for (final width in _midWindows) {
    testWidgets('at a $width window the recording state, the spectators and '
        'the followers are small chips in the header, not a pill and a row', (
      tester,
    ) async {
      await _pump(tester, width);

      expect(_inBar(find.byTooltip(_l10n.infoBar.spectators)), findsOneWidget);
      expect(_inBar(find.byTooltip(_l10n.infoBar.followers)), findsOneWidget);

      // The words are the tooltips now, not a row of their own.
      expect(_inBar(find.text(_l10n.infoBar.spectators)), findsNothing);
      expect(_inBar(find.text(_l10n.infoBar.followers)), findsNothing);

      expect(
        _logicalSize(tester, find.byKey(E2eKeys.gameRecChip)).width,
        lessThanOrEqualTo(140),
      );
    });

    testWidgets('at a $width window the players sit at the board, the '
        'opponent above it and the viewer below, each once', (tester) async {
      await _pump(tester, width, state: harnessGame(isRecordable: false));

      final board = _rect(tester, find.byType(BoardBlock));

      expect(_seat(harnessBlack.nickname), findsOneWidget);
      expect(_seat(harnessWhite.nickname), findsOneWidget);
      expect(
        _rect(tester, _seat(harnessBlack.nickname)).bottom,
        lessThanOrEqualTo(board.top + 0.5),
      );
      expect(
        _rect(tester, _seat(harnessWhite.nickname)).top,
        greaterThanOrEqualTo(board.bottom - 0.5),
      );
    });

    testWidgets('at a $width window a spectator gets black above the board '
        'and white below it', (tester) async {
      await _pump(
        tester,
        width,
        state: harnessGame(
          isRecordable: false,
          isSpectator: true,
          ownSide: null,
        ),
      );

      final board = _rect(tester, find.byType(BoardBlock));

      expect(
        _rect(tester, _seat(harnessBlack.nickname)).bottom,
        lessThanOrEqualTo(board.top + 0.5),
      );
      expect(
        _rect(tester, _seat(harnessWhite.nickname)).top,
        greaterThanOrEqualTo(board.bottom - 0.5),
      );
    });
  }

  testWidgets('at the narrowest tablet window a recorded game\'s header, '
      'with Hide, the spectator switch and every chip, still fits its row', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    // One pixel past the phone rung: the narrowest bar that carries the chips.
    await _pump(
      tester,
      Breakpoints.phone * GlobalUiScale.factor + 1,
      state: harnessGame(),
      room: room,
    );

    expect(tester.takeException(), isNull);
    expect(_inBar(find.byTooltip(_l10n.infoBar.followers)), findsOneWidget);
    expect(
      _logicalSize(tester, find.byType(InfoBarBlock)).height,
      lessThanOrEqualTo(200),
    );
  });

  for (final width in [..._midWindows, 390.0]) {
    testWidgets('at a $width window the clock of the side to move is lit '
        'and the other one dimmed', (tester) async {
      await _pump(tester, width, state: harnessGame(isRecordable: false));

      // Navy on the gold plate the clock is filled with (EG-809).
      expect(_clockColor(tester, harnessWhite.nickname), Palette.navy1);
      expect(_clockColor(tester, harnessBlack.nickname), Palette.inkDim);
    });
  }

  for (final width in _windows) {
    testWidgets('at a $width window Rematch sits in the result card, and the '
        'header carries no bar of its own for it', (tester) async {
      await _pump(tester, width);

      expect(
        find.descendant(
          of: find.byType(AnalysisBlock),
          matching: find.byKey(E2eKeys.gameBarRematch),
        ),
        findsOneWidget,
      );

      if (width < 1440) {
        expect(_inBar(find.text(_l10n.rematch)), findsNothing);
      }
    });
  }

  for (final width in [1440.0, ..._midWindows]) {
    testWidgets('at a $width window the board sits on a card of its own, a '
        'gap below the header', (tester) async {
      await _pump(tester, width);

      expect(_boardCard(), findsOneWidget);

      final gap =
          _rect(tester, _boardCard()).top -
          _rect(tester, find.byType(InfoBarBlock)).bottom;

      // Both edges are window pixels, so the gap is too.
      expect(
        gap / GlobalUiScale.factor,
        greaterThanOrEqualTo(AppSpacing.gap - 0.5),
      );
    });
  }

  group('the result card', () {
    Future<void> pumpOpen(WidgetTester tester) async {
      await _pump(tester, 1140, isPopupClosed: false);

      expect(find.byKey(E2eKeys.gameResult), findsOneWidget);
    }

    testWidgets('closes with the cross at its corner', (tester) async {
      await pumpOpen(tester);

      await tester.tap(
        find.descendant(
          of: find.byKey(E2eKeys.gameResult),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byKey(E2eKeys.gameResult), findsNothing);
    });

    testWidgets('closes with Escape', (tester) async {
      await pumpOpen(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byKey(E2eKeys.gameResult), findsNothing);
    });

    testWidgets('closes with a tap on the dimmed page around it', (
      tester,
    ) async {
      await pumpOpen(tester);

      await tester.tapAt(const Offset(8, 8));
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byKey(E2eKeys.gameResult), findsNothing);
    });

    testWidgets('stays open for a tap on the card itself', (tester) async {
      await pumpOpen(tester);

      await tester.tap(
        find.descendant(
          of: find.byKey(E2eKeys.gameResult),
          matching: find.text(_l10n.result.gameOver),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.byKey(E2eKeys.gameResult), findsOneWidget);
    });
  });
}
