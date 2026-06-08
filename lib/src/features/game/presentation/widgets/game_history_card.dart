import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide NavigationBar;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:linear_timer/linear_timer.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/navigation_bar.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_score_text.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

class GameHistoryCard extends HookConsumerWidget {
  const GameHistoryCard({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(gameId));

    return Card(
      color: context.appColors.backgroundSwatch.shade700,
      child: gameStateAsync.maybeWhen(
        data: (gameState) {
          final isBottomBarVisible = !const <GameStatus>[
            .aborted,
            .drawn,
            .finished,
            .givenUp,
            .waitingForOpponent,
          ].contains(gameState.status);

          return Column(
            crossAxisAlignment: .stretch,
            children: [
              Row(
                mainAxisSize: .max,
                children: [
                  IconButton(icon: const Icon(Icons.cached), onPressed: () {}),
                  const Spacer(),
                  NavigationBar(
                    onFirst: () => ref
                        .read(gameHistoryControllerProvider(gameId).notifier)
                        .first(),
                    onPrevious: () => ref
                        .read(gameHistoryControllerProvider(gameId).notifier)
                        .previous(),
                    onNext: () => ref
                        .read(gameHistoryControllerProvider(gameId).notifier)
                        .next(),
                    onLast: () => ref
                        .read(gameHistoryControllerProvider(gameId).notifier)
                        .last(),
                  ),
                ],
              ),
              const Divider(),
              Container(
                constraints: const BoxConstraints(
                  minHeight: 70,
                  maxHeight: 226,
                ),
                decoration: BoxDecoration(
                  color: context.appColors.backgroundSwatch.shade800,
                  borderRadius: !isBottomBarVisible
                      ? const BorderRadius.only(
                          bottomLeft: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        )
                      : null,
                ),
                padding: const EdgeInsets.all(8),
                child: gameState.lastMove == null && gameState.ownSide != null
                    ? _Greeting(gameState: gameState)
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            Wrap(
                              crossAxisAlignment: .start,
                              runSpacing: 8,
                              runAlignment: .start,
                              spacing: 8,
                              children: gameState.history
                                  .slices(2)
                                  .mapIndexed(
                                    (index, moves) => _MovePair(
                                      index: index,
                                      gameId: gameId,
                                      movePair: moves,
                                    ),
                                  )
                                  .toList(),
                            ),
                            const Spacer10(),
                            _GameStatus(gameState: gameState),
                          ],
                        ),
                      ),
              ),
              if (isBottomBarVisible && !gameState.isSpectator) ...[
                const Divider(),
                _GameControls(gameId: gameId),
              ],
            ],
          );
        },
        orElse: () => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 200),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class _MovePair extends ConsumerWidget {
  const _MovePair({
    // ignore: unused_element
    required this.index,
    required this.gameId,
    required this.movePair,
  });

  final String gameId;
  final int index;
  final List<Move> movePair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyGameStateAsync = ref.watch(
      gameHistoryControllerProvider(gameId),
    );

    return Row(
      mainAxisSize: .min,
      children: [
        Text(
          '${index + 1}. ',
          style: context.bodyLargeTextStyle!.copyWith(color: Colors.grey),
        ),
        ...movePair.map(
          (move) => historyGameStateAsync.maybeWhen(
            data: (historyGameState) => _Move(
              gameId: gameId,
              isSelected: historyGameState.lastMove?.number == move.number,
              move: move,
            ),
            orElse: () => _Move(gameId: gameId, move: move),
          ),
        ),
      ],
    );
  }
}

class _GameControls extends HookConsumerWidget {
  const _GameControls({
    // ignore: unused_element
    required this.gameId,
  });

  final String gameId;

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
      () => ref.read(gameControllerProvider(gameId).notifier).acceptDraw(),
      onDeny: () =>
          ref.read(gameControllerProvider(gameId).notifier).declineDraw(),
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
      () => ref.read(gameControllerProvider(gameId).notifier).offerDraw(),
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
      () => ref.read(gameControllerProvider(gameId).notifier).offerRevertMove(),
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
      () => ref.read(gameControllerProvider(gameId).notifier).resign(),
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
          ref.read(gameControllerProvider(gameId).notifier).acceptRevertMove(),
      onDeny: () =>
          ref.read(gameControllerProvider(gameId).notifier).declineRevertMove(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(currentUserProvider);
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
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
                              .read(gameControllerProvider(gameId).notifier)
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

class _GameStatus extends StatelessWidget {
  const _GameStatus({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        GameScoreText(
          gameState: gameState,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        ),
        GameEndingText(
          gameState: gameState,
          style: context.bodySmallTextStyle!.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

class _Move extends ConsumerWidget {
  const _Move({
    // ignore: unused_element
    required this.gameId,
    required this.move,
    this.isSelected = false,
  });

  final String gameId;
  final Move move;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: isSelected ? context.colorSchemePrimary : Colors.transparent,
      child: InkWell(
        hoverColor: context.colorSchemePrimary,
        onTap: () {
          ref
              .read(gameHistoryControllerProvider(gameId).notifier)
              .go(move.number!);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            move.san ?? '',
            style: context.appText.algebraic.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle(
      style: context.bodySmallTextStyle!.copyWith(color: Colors.white),
      child: Row(
        children: [
          const Icon(Icons.info, color: Colors.white, size: 30),
          const Spacer8(),
          Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(
                context.t.game.gameHistory.youPlayPieces(
                  context: SideContext.values.byName(gameState.ownSide!.name),
                ),
              ),
              if (gameState.currentSide == gameState.ownSide)
                Text(context.t.game.gameHistory.itsYourTurn),
            ],
          ),
        ],
      ),
    );
  }
}
