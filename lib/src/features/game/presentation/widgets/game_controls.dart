import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:linear_timer/linear_timer.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// How the controls are laid out.
enum GameControlsStyle {
  /// A row of icon buttons, under the full move list.
  icons,

  /// The mockup's compact pair: one phase button (Abort, then Resign) and a
  /// "…" menu with the draw, the fifteen seconds and the move-back.
  menu,

  /// The same pair stacked, for the wide info bar's narrow controls column:
  /// the phase button over the "…" menu. A question it has to ask is scaled
  /// to the column rather than allowed to push the players' plates aside.
  bar,
}

/// What a player may do with [gameState] right now. One answer for both
/// styles, so the menu and the icon row cannot disagree.
typedef ControlsAvailability = ({
  bool canAbort,
  bool canResign,
  bool canOfferDraw,
  bool hasClock,
  bool canAddTime,
  bool canTakeback,

  /// Whether money is on the board. A staked game has no takeback and no gift
  /// of time (GR-INTER-22): neither is offered, and the server refuses both.
  bool isStaked,
});

ControlsAvailability controlsAvailabilityOf(GameState gameState) {
  final firstMovesAreMade = gameState.fullMoves >= 2;
  final isStaked = !(gameState.lobbyGame?.bet.isZero ?? true);

  return (
    // An abort is for a game neither player has committed a move to; after
    // that only a resignation ends it.
    canAbort: !firstMovesAreMade,
    canResign: firstMovesAreMade,
    // Locked while one is on the table — pressing again only earned an
    // OFFER_ALREADY_SENT from the server.
    canOfferDraw: firstMovesAreMade && gameState.status != .drawOffered,
    hasClock: gameState.lobbyGame?.timeLimit == .limited,
    // Nothing is generous about giving time to a game nobody has committed a
    // move to.
    canAddTime: firstMovesAreMade && !isStaked,
    canTakeback: firstMovesAreMade && !isStaked,
    isStaked: isStaked,
  );
}

/// Draw / resign / abort / take-back, with their confirmation steps.
///
/// Lives outside `HistoryBlock` because the phone tier shows the controls next
/// to the compact move bar rather than under the full move list.
class GameControls extends HookConsumerWidget {
  const GameControls({super.key, required this._gameId, this.style = .icons});

  final String _gameId;

  final GameControlsStyle style;

  Widget _renderConfirmation(
    BuildContext context,
    WidgetRef ref,
    String title,
    VoidCallback onConfirm, {
    bool isRequest = true,
    ValueNotifier<Widget?>? holder,
    VoidCallback? onDeny,
    Key? confirmKey,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            title,
            style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
          ),
        ),
        if (isRequest)
          LinearTimer(
            backgroundColor: Colors.transparent,
            duration: const Duration(seconds: 5),
            forward: false,
            onTimerEnd: () => holder?.value = null,
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: .spaceAround,
            children: [
              TextButton.icon(
                key: confirmKey,
                icon: const Icon(Icons.check),
                label: Text(
                  isRequest ? context.t.common.send : context.t.common.accept,
                ),
                onPressed: () {
                  holder?.value = null;
                  onConfirm();
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.close),
                label: Text(
                  isRequest
                      ? context.t.common.cancel
                      : context.t.common.decline,
                ),
                onPressed: () {
                  holder?.value = null;
                  onDeny?.call();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _renderOfferRevertMoveConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) {
    return _renderConfirmation(
      context,
      ref,
      context.t.game.gameControls.offerRevertMove,
      holder: holder,
      confirmKey: E2eKeys.gameTakebackConfirm,
      () =>
          ref.read(gameControllerProvider(_gameId).notifier).offerRevertMove(),
    );
  }

  Widget _renderResignConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) {
    return _renderConfirmation(
      context,
      ref,
      context.t.game.gameControls.resign,
      holder: holder,
      confirmKey: E2eKeys.gameResignConfirm,
      () => ref.read(gameControllerProvider(_gameId).notifier).resign(),
    );
  }

  Widget _renderOfferDrawConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) {
    return _renderConfirmation(
      context,
      ref,
      context.t.game.gameControls.offerDraw,
      holder: holder,
      confirmKey: E2eKeys.gameOfferDrawConfirm,
      () => ref.read(gameControllerProvider(_gameId).notifier).offerDraw(),
    );
  }

  Widget _renderRevertMoveConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) {
    return _renderConfirmation(
      context,
      ref,
      context.t.game.gameControls.revertMoveOfferReceived,
      isRequest: false,
      () =>
          ref.read(gameControllerProvider(_gameId).notifier).acceptRevertMove(),
      onDeny: () => ref
          .read(gameControllerProvider(_gameId).notifier)
          .declineRevertMove(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));
    final areActionsConfirmed = ref.watch(areStakeActionsConfirmedProvider);
    final confirmationHolder = useState<Widget?>(null);
    final authUser = authUserAsync.value;

    final meIsOfferer =
        authUser != null &&
        gameStateAsync.hasValue &&
        gameStateAsync.value != null &&
        gameStateAsync.requireValue.offerNickname == authUser.nickname;

    final latest = gameStateAsync.value;

    final addTime = _useAddTime(
      ref,
      _gameId,
      opponentClock: latest == null
          ? Duration.zero
          : (latest.ownSide == .black
                ? latest.whitePlayerTime
                : latest.blackPlayerTime),
    );

    return gameStateAsync.maybeWhen(
      data: (gameState) {
        final availability = controlsAvailabilityOf(gameState);
        // Read when pressed, not when built: nothing keeps the controller
        // alive in between, and a menu item fires after its route is gone.
        GameController controller() =>
            ref.read(gameControllerProvider(_gameId).notifier);

        // "Confirm resign & draw offers": the player's own choice about
        // whether the two actions that can hand a staked game over cost one
        // tap or two.
        void askResign() {
          if (!areActionsConfirmed) {
            controller().resign();

            return;
          }

          confirmationHolder.value = _renderResignConfirmation(
            context,
            ref,
            confirmationHolder,
          );
        }

        void askOfferDraw() {
          if (!areActionsConfirmed) {
            controller().offerDraw();

            return;
          }

          confirmationHolder.value = _renderOfferDrawConfirmation(
            context,
            ref,
            confirmationHolder,
          );
        }

        void askTakeback() =>
            confirmationHolder.value = _renderOfferRevertMoveConfirmation(
              context,
              ref,
              confirmationHolder,
            );

        final onAddTime = availability.canAddTime && !addTime.isPending
            ? addTime.ask
            : null;

        // The bar's column sizes itself to its content, and a question's
        // countdown line needs a width to be drawn in.
        Widget question(Widget asked) =>
            style == .bar ? SizedBox(width: 230, child: asked) : asked;

        return switch (gameState.status) {
          .revertMoveOffered when !meIsOfferer => question(
            _renderRevertMoveConfirmation(context, ref, confirmationHolder),
          ),
          _ when confirmationHolder.value != null => question(
            confirmationHolder.value!,
          ),
          _ => switch (style) {
            .menu || .bar => _MenuControls(
              availability: availability,
              isStacked: style == .bar,
              onAbort: () => controller().abort(),
              onResign: askResign,
              onOfferDraw: askOfferDraw,
              onAddTime: onAddTime,
              onTakeback: askTakeback,
            ),
            .icons => Row(
              children: [
                if (availability.canAbort)
                  IconButton(
                    key: E2eKeys.gameAbort,
                    icon: const Icon(Icons.clear),
                    onPressed: () => controller().abort(),
                  ),
                if (availability.canTakeback)
                  IconButton(
                    key: E2eKeys.gameTakeback,
                    icon: const Icon(Icons.reply),
                    onPressed: askTakeback,
                  ),
                TextButton(
                  key: E2eKeys.gameOfferDraw,
                  // Asks first, like the "…" menu's entry, while the player
                  // keeps "Confirm resign & draw offers" on. With it off it
                  // is sent straight away and the board's own pending-offer
                  // row — which can be taken back — is the safety net.
                  onPressed: availability.canOfferDraw ? askOfferDraw : null,
                  child: Text(
                    '½',
                    style: AppText.bodyStrong.copyWith(color: Palette.yellow),
                  ),
                ),
                IconButton(
                  key: E2eKeys.gameResign,
                  icon: const Icon(Icons.flag),
                  onPressed: availability.canResign ? askResign : null,
                ),
                // The mockup's fourth action. Only on a board with a clock to
                // credit, and never before the game is under way.
                if (availability.hasClock && !availability.isStaked)
                  _AddTimeButton(onPressed: onAddTime),
              ],
            ),
          },
        };
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// One ask for fifteen seconds per answer.
///
/// A gift of time is additive on the server — every delivered press counts,
/// up to the cap — so a double tap must not be two presses: after an ask the
/// controls wait for the frame that shows the other clock higher than when it
/// asked, or for the answer timeout — a gift the server declined silently,
/// past the per-round cap, never shows on the clock. A hook rather than the
/// button's own state, so the icon row and the "…" menu share the one wait.
({bool isPending, VoidCallback ask}) _useAddTime(
  WidgetRef ref,
  String gameId, {
  required Duration opponentClock,
}) {
  const answerTimeout = Duration(seconds: 3);

  final isPending = useState(false);
  final clockAtAsk = useRef<Duration?>(null);

  // Going up is the answer: a move or an evaluation frame only takes from it.
  useEffect(() {
    final asked = clockAtAsk.value;

    if (asked != null && opponentClock > asked) {
      clockAtAsk.value = null;
      isPending.value = false;
    }

    return null;
  }, [opponentClock]);

  useEffect(() {
    if (!isPending.value) return null;

    final timer = Timer(answerTimeout, () {
      clockAtAsk.value = null;
      isPending.value = false;
    });

    return timer.cancel;
  }, [isPending.value]);

  return (
    isPending: isPending.value,
    ask: () {
      clockAtAsk.value = opponentClock;
      isPending.value = true;
      ref.read(gameControllerProvider(gameId).notifier).addTime();
    },
  );
}

/// "+15 sec" — the one action on the bar that helps the other player.
///
/// Labelled rather than a bare glyph, because a plus sign on a board played for
/// money reads as adding a stake. The seconds are the server's constant; the
/// button only asks.
class _AddTimeButton extends StatelessWidget {
  const _AddTimeButton({required this._onPressed});

  /// Null while it may not ask: before the game is under way, or while an
  /// ask waits for its answer.
  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: _onPressed,
      icon: const Icon(Icons.more_time, size: 18),
      label: Text(
        context.t.game.controls.addTime,
        style: AppText.caption.copyWith(fontWeight: FontWeight.w700),
      ),
      style: TextButton.styleFrom(
        foregroundColor: Palette.yellowSoft,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: .shrinkWrap,
      ),
    );
  }
}

enum _MenuItem { draw, addTime, takeback }

/// `.mmb` — the compact pair: a phase button and the "…" menu
/// (`mobile.jsx` 207-213, `panels.jsx` 142-160).
class _MenuControls extends StatelessWidget {
  const _MenuControls({
    required this._availability,
    this._isStacked = false,
    required this._onAbort,
    required this._onResign,
    required this._onOfferDraw,
    required this._onAddTime,
    required this._onTakeback,
  });

  final ControlsAvailability _availability;

  /// The phase button over the menu, each as wide as the column, instead of
  /// side by side.
  final bool _isStacked;

  static const double _stackedMinWidth = 110;
  final VoidCallback _onAbort;
  final VoidCallback _onResign;
  final VoidCallback _onOfferDraw;
  final VoidCallback? _onAddTime;
  final VoidCallback _onTakeback;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game;

    final menuItems = <PopupMenuEntry<_MenuItem>>[
      PopupMenuItem(
        key: E2eKeys.gameOfferDraw,
        value: .draw,
        enabled: _availability.canOfferDraw,
        child: _MenuItemRow(
          lead: Text(
            '½',
            style: AppText.bodyStrong.copyWith(color: Palette.yellow),
          ),
          label: l10n.infoBar.offerDraw,
        ),
      ),
      if (_availability.hasClock && !_availability.isStaked)
        PopupMenuItem(
          value: .addTime,
          enabled: _onAddTime != null,
          child: _MenuItemRow(
            lead: const Icon(Icons.more_time, size: 16, color: Palette.yellow),
            label: l10n.controls.addTimeOffer,
          ),
        ),
      if (!_availability.isStaked)
        PopupMenuItem(
          key: E2eKeys.gameTakeback,
          value: .takeback,
          enabled: _availability.canTakeback,
          child: _MenuItemRow(
            lead: const Icon(Icons.reply, size: 16, color: Palette.yellow),
            label: l10n.infoBar.proposeMoveBack,
          ),
        ),
    ];

    void onSelected(_MenuItem item) => switch (item) {
      .draw => _onOfferDraw(),
      .addTime => _onAddTime?.call(),
      .takeback => _onTakeback(),
    };

    if (_isStacked) {
      final phaseStyle = TextButton.styleFrom(
        foregroundColor: _availability.canAbort ? Palette.inkDim : Palette.red,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        minimumSize: const Size.fromHeight(32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: BorderSide(
          color: _availability.canAbort
              ? Palette.lineStrong
              : Palette.redFill16,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppText.label.copyWith(fontSize: 11.5, letterSpacing: 0),
      );

      // As wide as it will be once the first moves are made: "Resign" is the
      // longer label, and a column that grew when Abort turned into it would
      // move the players' plates under the pointer.
      return ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _stackedMinWidth),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 5,
            children: [
              if (_availability.canAbort)
                TextButton.icon(
                  key: E2eKeys.gameAbort,
                  onPressed: _onAbort,
                  style: phaseStyle,
                  icon: const Icon(Icons.close, size: 13),
                  label: Text(l10n.controls.abort),
                )
              else
                TextButton.icon(
                  key: E2eKeys.gameResign,
                  onPressed: _availability.canResign ? _onResign : null,
                  style: phaseStyle,
                  icon: const Icon(Icons.flag, size: 13),
                  label: Text(l10n.infoBar.resign),
                ),
              PopupMenuButton<_MenuItem>(
                key: E2eKeys.gameMoreMenu,
                tooltip: l10n.controls.more,
                color: Palette.navy3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                  side: const BorderSide(color: Palette.lineStrong),
                ),
                onSelected: onSelected,
                itemBuilder: (context) => menuItems,
                child: Container(
                  height: 32,
                  alignment: .center,
                  decoration: BoxDecoration(
                    border: Border.all(color: Palette.lineStrong),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.more_horiz,
                    size: 15,
                    color: Palette.inkDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: .end,
      children: [
        if (_availability.canAbort)
          TextButton.icon(
            key: E2eKeys.gameAbort,
            onPressed: _onAbort,
            icon: const Icon(Icons.close, size: 16),
            label: Text(l10n.controls.abort),
            style: TextButton.styleFrom(foregroundColor: Palette.inkDim),
          )
        else
          TextButton.icon(
            key: E2eKeys.gameResign,
            onPressed: _availability.canResign ? _onResign : null,
            icon: const Icon(Icons.flag_outlined, size: 16),
            label: Text(l10n.infoBar.resign),
            style: TextButton.styleFrom(foregroundColor: Palette.red),
          ),
        PopupMenuButton<_MenuItem>(
          key: E2eKeys.gameMoreMenu,
          tooltip: l10n.controls.more,
          icon: const Icon(Icons.more_horiz, size: 18),
          onSelected: onSelected,
          itemBuilder: (context) => menuItems,
        ),
      ],
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({required this._lead, required this._label});

  final Widget _lead;
  final String _label;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        SizedBox(width: 18, child: Center(child: _lead)),
        Flexible(child: Text(_label)),
      ],
    );
  }
}
