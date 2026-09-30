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
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Draw / resign / abort / take-back, with their confirmation steps.
///
/// Lives outside `HistoryBlock` because the phone tier shows the controls next
/// to the compact move bar rather than under the full move list.
class GameControls extends HookConsumerWidget {
  const GameControls({super.key, required this._gameId});

  final String _gameId;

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
    final confirmationHolder = useState<Widget?>(null);
    final authUser = authUserAsync.value;

    final meIsOfferer =
        authUser != null &&
        gameStateAsync.hasValue &&
        gameStateAsync.value != null &&
        gameStateAsync.requireValue.offerNickname == authUser.nickname;

    return gameStateAsync.maybeWhen(
      data: (gameState) {
        final firstMovesAreMade = gameState.fullMoves >= 2;
        final isOfferPending = gameState.status == .drawOffered;

        return switch (gameState.status) {
          .revertMoveOffered when !meIsOfferer => _renderRevertMoveConfirmation(
            context,
            ref,
            confirmationHolder,
          ),
          _ =>
            confirmationHolder.value != null
                ? confirmationHolder.value!
                : Row(
                    children: [
                      if (!firstMovesAreMade)
                        IconButton(
                          key: E2eKeys.gameAbort,
                          icon: const Icon(Icons.clear),
                          onPressed: () => ref
                              .read(gameControllerProvider(_gameId).notifier)
                              .abort(),
                        ),
                      if (firstMovesAreMade)
                        IconButton(
                          key: E2eKeys.gameTakeback,
                          icon: const Icon(Icons.reply),
                          onPressed: () => confirmationHolder.value =
                              _renderOfferRevertMoveConfirmation(
                                context,
                                ref,
                                confirmationHolder,
                              ),
                        ),
                      TextButton(
                        key: E2eKeys.gameOfferDraw,
                        // Sent straight away, like the "…" menu's entry: the
                        // board now shows the sender their pending offer with a
                        // way to take it back, which is a plainer safety net
                        // than a five-second timer in a side panel. Locked
                        // while one is on the table — pressing again only
                        // earned an OFFER_ALREADY_SENT from the server.
                        onPressed: firstMovesAreMade && !isOfferPending
                            ? () => ref
                                  .read(
                                    gameControllerProvider(_gameId).notifier,
                                  )
                                  .offerDraw()
                            : null,
                        child: Text(
                          '½',
                          style: AppText.bodyStrong.copyWith(
                            color: Palette.yellow,
                          ),
                        ),
                      ),
                      IconButton(
                        key: E2eKeys.gameResign,
                        icon: const Icon(Icons.flag),
                        onPressed: firstMovesAreMade
                            ? () => confirmationHolder.value =
                                  _renderResignConfirmation(
                                    context,
                                    ref,
                                    confirmationHolder,
                                  )
                            : null,
                      ),
                      // The mockup's fourth action. Only on a board with a
                      // clock to credit, and never before the game is under
                      // way — there is nothing generous about giving time to
                      // a game neither player has committed a move to.
                      if (gameState.lobbyGame?.timeLimit == .limited)
                        _AddTimeButton(
                          gameId: _gameId,
                          isEnabled: firstMovesAreMade,
                          opponentClock: gameState.ownSide == .black
                              ? gameState.whitePlayerTime
                              : gameState.blackPlayerTime,
                        ),
                    ],
                  ),
        };
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// "+15 sec" — the one action on the bar that helps the other player.
///
/// Labelled rather than a bare glyph, because a plus sign on a board played for
/// money reads as adding a stake. The seconds are the server's constant; the
/// button only asks.
class _AddTimeButton extends HookConsumerWidget {
  const _AddTimeButton({
    required this._gameId,
    required this._isEnabled,
    required this._opponentClock,
  });

  /// How long the button waits for an answer that never shows on the clock
  /// — a gift the server declined silently, past the per-round cap — before
  /// it asks again.
  static const _answerTimeout = Duration(seconds: 3);

  final String _gameId;
  final bool _isEnabled;

  /// The clock the gift lands on, as the last frame reported it. Going up
  /// is the answer: a move or an evaluation frame only takes from it.
  final Duration _opponentClock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One ask per answer. A gift of time is additive on the server — every
    // delivered press counts, up to the cap — so a double tap must not be
    // two presses: after a tap the button waits for the frame that shows the
    // other clock higher than when it asked, or for the answer timeout.
    final isPending = useState(false);
    final clockAtAsk = useRef<Duration?>(null);

    useEffect(() {
      final asked = clockAtAsk.value;

      if (asked != null && _opponentClock > asked) {
        clockAtAsk.value = null;
        isPending.value = false;
      }

      return null;
    }, [_opponentClock]);

    useEffect(() {
      if (!isPending.value) return null;

      final timer = Timer(_answerTimeout, () {
        clockAtAsk.value = null;
        isPending.value = false;
      });

      return timer.cancel;
    }, [isPending.value]);

    return TextButton.icon(
      onPressed: _isEnabled && !isPending.value
          ? () {
              clockAtAsk.value = _opponentClock;
              isPending.value = true;
              ref.read(gameControllerProvider(_gameId).notifier).addTime();
            }
          : null,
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
