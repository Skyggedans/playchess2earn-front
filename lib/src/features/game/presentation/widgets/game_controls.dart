import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:linear_timer/linear_timer.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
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

  Widget _renderDrawConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) {
    return _renderConfirmation(
      context,
      ref,
      context.t.game.gameControls.drawOfferReceived,
      isRequest: false,
      () => ref.read(gameControllerProvider(_gameId).notifier).acceptDraw(),
      onDeny: () =>
          ref.read(gameControllerProvider(_gameId).notifier).declineDraw(),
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
      () => ref.read(gameControllerProvider(_gameId).notifier).offerDraw(),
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

        return switch (gameState.status) {
          .drawOffered when !meIsOfferer => _renderDrawConfirmation(
            context,
            ref,
            confirmationHolder,
          ),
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
                          icon: const Icon(Icons.clear),
                          onPressed: () => ref
                              .read(gameControllerProvider(_gameId).notifier)
                              .abort(),
                        ),
                      if (firstMovesAreMade)
                        IconButton(
                          icon: const Icon(Icons.reply),
                          onPressed: () => confirmationHolder.value =
                              _renderOfferRevertMoveConfirmation(
                                context,
                                ref,
                                confirmationHolder,
                              ),
                        ),
                      TextButton(
                        onPressed: firstMovesAreMade
                            ? () => confirmationHolder.value =
                                  _renderOfferDrawConfirmation(
                                    context,
                                    ref,
                                    confirmationHolder,
                                  )
                            : null,
                        child: Text(
                          '½',
                          style: context.titleSmallTextStyle!.copyWith(
                            color: context.colorSchemePrimary,
                          ),
                        ),
                      ),
                      IconButton(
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
                    ],
                  ),
        };
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
