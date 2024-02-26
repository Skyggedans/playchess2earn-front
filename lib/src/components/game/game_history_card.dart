import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide NavigationBar;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:linear_timer/linear_timer.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/game.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GameHistoryCard extends HookConsumerWidget {
  const GameHistoryCard({
    super.key,
    required this.gameId,
  });

  final String gameId;

  void _handleMoveSelected(WidgetRef ref, GameState gameState, Move move) {
    final feed = move.number == gameState.lastMove?.number
        ? GameStateSource.realtime
        : GameStateSource.history;

    ref.read(gameStateSwitcherProvider(gameId).notifier).setFeed(feed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
    final navigatorGameStateAsync =
        ref.watch(gameNavigationControllerProvider(gameId));
    final gameStateFeed = useState(GameStateSource.realtime);

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(gameId));

    return Card(
      color: context.appColors.backgroundSwatch.shade700,
      child: gameStateAsync.maybeWhen(
        data: (gameState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                IconButton(
                  icon: const Icon(Icons.cached),
                  onPressed: () {
                    gameStateFeed.value =
                        gameStateFeed.value == GameStateSource.realtime
                            ? GameStateSource.history
                            : GameStateSource.realtime;

                    ref
                        .read(gameStateSwitcherProvider(gameId).notifier)
                        .setFeed(gameStateFeed.value);
                  },
                ),
                const Spacer(),
                NavigationBar(
                  onFirst: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .first(),
                  onPrevious: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .previous(),
                  onNext: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .next(),
                  onLast: () => ref
                      .read(gameNavigationControllerProvider(gameId).notifier)
                      .last(),
                ),
              ],
            ),
            const Divider(),
            Container(
              color: context.appColors.backgroundSwatch.shade800,
              constraints: const BoxConstraints(
                minHeight: 70,
              ),
              padding: const EdgeInsets.all(8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.start,
                runSpacing: 8,
                runAlignment: WrapAlignment.start,
                spacing: 8,
                children: gameState.history
                    .mapIndexed(
                      (index, move) => navigatorGameStateAsync.maybeWhen(
                        data: (navigatorGameState) => _Move(
                          gameId: gameId,
                          selected: navigatorGameState.lastMove?.number ==
                              move.number,
                          move: move,
                          onMoveSelected: (move) =>
                              _handleMoveSelected(ref, gameState, move),
                        ),
                        orElse: () => _Move(
                          gameId: gameId,
                          move: move,
                          onMoveSelected: (move) =>
                              _handleMoveSelected(ref, gameState, move),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const Divider(),
            _GameControls(
              gameId: gameId,
            ),
          ],
        ),
        orElse: () => const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _GameControls extends HookConsumerWidget {
  const _GameControls({
    // ignore: unused_element
    super.key,
    required this.gameId,
  });

  final String gameId;

  Widget _renderConfirmation(
    BuildContext context,
    WidgetRef ref,
    String title,
    VoidCallback onConfirm, {
    bool isRequest = true,
    ValueNotifier<Widget?>? placeholder,
    VoidCallback? onDeny,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            title,
            style: context.bodyMediumTextStyle!.copyWith(
              color: Colors.white,
            ),
          ),
        ),
        if (isRequest)
          LinearTimer(
            backgroundColor: Colors.transparent,
            duration: const Duration(seconds: 5),
            forward: false,
            onTimerEnd: () => placeholder?.value = null,
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.check),
                label:
                    Text(isRequest ? context.l10n.send : context.l10n.accept),
                onPressed: () {
                  placeholder?.value = null;
                  onConfirm();
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.close),
                label: Text(
                    isRequest ? context.l10n.cancel : context.l10n.decline),
                onPressed: () {
                  placeholder?.value = null;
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
  ) =>
      _renderConfirmation(
        context,
        ref,
        context.l10n.gameControls_drawOfferReceived,
        isRequest: false,
        () => ref.read(gameControllerProvider(gameId).notifier).confirmDraw(),
        onDeny: () =>
            ref.read(gameControllerProvider(gameId).notifier).cancelDraw(),
      );

  Widget _renderOfferDrawConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) =>
      _renderConfirmation(
        context,
        ref,
        context.l10n.gameControls_offerDraw,
        placeholder: holder,
        () => ref.read(gameControllerProvider(gameId).notifier).offerDraw(),
      );

  Widget _renderOfferRevertMoveConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) =>
      _renderConfirmation(
        context,
        ref,
        context.l10n.gameControls_offerRevertMove,
        placeholder: holder,
        () =>
            ref.read(gameControllerProvider(gameId).notifier).offerRevertMove(),
      );

  Widget _renderResignConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) =>
      _renderConfirmation(
        context,
        ref,
        context.l10n.gameControls_resign,
        placeholder: holder,
        () => ref.read(gameControllerProvider(gameId).notifier).resign(),
      );

  Widget _renderRevertMoveConfirmation(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<Widget?> holder,
  ) =>
      _renderConfirmation(
        context,
        ref,
        context.l10n.gameControls_revertMoveOfferReceived,
        isRequest: false,
        () => ref
            .read(gameControllerProvider(gameId).notifier)
            .confirmRevertMove(),
        onDeny: () => ref
            .read(gameControllerProvider(gameId).notifier)
            .cancelRevertMove(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
    final confirmationHolder = useState<Widget?>(null);

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        GameStatus.drawOffered =>
          _renderDrawConfirmation(context, ref, confirmationHolder),
        GameStatus.revertMoveOffered =>
          _renderRevertMoveConfirmation(context, ref, confirmationHolder),
        _ => confirmationHolder.value != null
            ? confirmationHolder.value!
            : Row(
                children: [
                  if (gameState.lastMove == null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => ref
                          .read(gameControllerProvider(gameId).notifier)
                          .giveUp(),
                    ),
                  if (gameState.lastMove != null)
                    IconButton(
                      icon: const Icon(Icons.reply),
                      onPressed: () => confirmationHolder.value =
                          _renderOfferRevertMoveConfirmation(
                              context, ref, confirmationHolder),
                    ),
                  IconButton(
                    icon: const Icon(Icons.handshake),
                    onPressed: () => confirmationHolder.value =
                        _renderOfferDrawConfirmation(
                            context, ref, confirmationHolder),
                  ),
                  IconButton(
                    icon: const Icon(Icons.flag),
                    onPressed: () => confirmationHolder.value =
                        _renderResignConfirmation(
                            context, ref, confirmationHolder),
                  ),
                ],
              ),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _Move extends ConsumerWidget {
  const _Move({
    // ignore: unused_element
    super.key,
    required this.gameId,
    required this.move,
    required this.onMoveSelected,
    this.selected = false,
  });

  final String gameId;
  final Move move;
  final void Function(Move move) onMoveSelected;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: selected ? context.primaryColor : Colors.transparent,
      child: InkWell(
        hoverColor: context.primaryColor,
        onTap: () {
          ref
              .read(gameNavigationControllerProvider(gameId).notifier)
              .go(move.number!);

          onMoveSelected(move);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${move.number}. ',
                style: context.bodyLargeTextStyle!.copyWith(
                  color: Colors.grey,
                ),
              ),
              Text(
                move.san ?? '',
                style: context.appText.algebraic.copyWith(
                  color: Colors.white,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
