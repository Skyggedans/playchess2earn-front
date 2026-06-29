import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:linear_timer/linear_timer.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_score_text.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

class HistoryBlock extends HookConsumerWidget {
  const HistoryBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(_gameId));

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: gameStateAsync.maybeWhen(
        data: (gameState) {
          final isBottomBarVisible = !const <GameStatus>[
            .aborted,
            .drawn,
            .finished,
            .resigned,
            .waitingForOpponent,
          ].contains(gameState.status);

          return Column(
            crossAxisAlignment: .stretch,
            children: [
              _MoveNav(gameId: _gameId),
              Container(
                constraints: const BoxConstraints(
                  minHeight: 70,
                  maxHeight: 226,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: gameState.lastMove == null && gameState.ownSide != null
                    ? _Greeting(gameState: gameState)
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            ...gameState.history
                                .slices(2)
                                .mapIndexed(
                                  (index, moves) => _MoveRow(
                                    index: index,
                                    gameId: _gameId,
                                    movePair: moves,
                                  ),
                                ),
                            _GameStatus(gameState: gameState),
                          ],
                        ),
                      ),
              ),
              if (isBottomBarVisible && !gameState.isSpectator) ...[
                Container(height: 1, color: Palette.line),
                _GameControls(gameId: _gameId),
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

/// `move-nav` — the flip button and the first/prev/next/last pager.
class _MoveNav extends ConsumerWidget {
  const _MoveNav({required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.read(gameHistoryControllerProvider(_gameId).notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          _NavButton(icon: Icons.cached, onTap: () {}),
          Row(
            spacing: 2,
            children: [
              _NavButton(icon: Icons.first_page, onTap: history.first),
              _NavButton(icon: Icons.chevron_left, onTap: history.previous),
              _NavButton(icon: Icons.chevron_right, onTap: history.next),
              _NavButton(icon: Icons.last_page, onTap: history.last),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this._icon, required this._onTap});

  final IconData _icon;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        hoverColor: Palette.navy3,
        onTap: _onTap,
        child: SizedBox(
          width: 26,
          height: 26,
          child: Icon(_icon, size: 15, color: Palette.inkDim),
        ),
      ),
    );
  }
}

/// `mv-row` — "1. | e4 | e5": the move number gutter and both half-moves.
class _MoveRow extends ConsumerWidget {
  const _MoveRow({
    required this._index,
    required this._gameId,
    required this._movePair,
  });

  final String _gameId;
  final int _index;
  final List<Move> _movePair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentNumber = ref
        .watch(gameHistoryControllerProvider(_gameId))
        .value
        ?.lastMove
        ?.number;

    return ColoredBox(
      color: _index.isEven
          ? Palette.ink.withValues(alpha: 0.02)
          : Colors.transparent,
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${_index + 1}.',
              textAlign: .center,
              style: AppText.statusLabel.copyWith(fontSize: 12.5),
            ),
          ),
          ..._movePair.map(
            (move) => Expanded(
              child: _MoveCell(
                gameId: _gameId,
                move: move,
                isSelected: currentNumber == move.number,
              ),
            ),
          ),
          if (_movePair.length < 2) const Expanded(child: SizedBox.shrink()),
        ],
      ),
    );
  }
}

class _GameControls extends HookConsumerWidget {
  const _GameControls({
    // ignore: unused_element
    required this._gameId,
  });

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

class _GameStatus extends StatelessWidget {
  const _GameStatus({required this._gameState});

  final GameState _gameState;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        GameScoreText(
          gameState: _gameState,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        ),
        GameEndingText(
          gameState: _gameState,
          style: context.bodySmallTextStyle!.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

/// `mv` — a clickable half-move; the current one is gold on dark. Hover is
/// tracked manually: an InkWell hover overlay keeps its colour from the
/// moment the pointer entered, so it would keep painting the dark highlight
/// over a cell that just became selected.
class _MoveCell extends HookConsumerWidget {
  const _MoveCell({
    required this._gameId,
    required this._move,
    this._isSelected = false,
  });

  final String _gameId;
  final Move _move;
  final bool _isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hovered = useState(false);

    final background = _isSelected
        ? Palette.yellow
        : hovered.value
        ? Palette.navy3
        : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => hovered.value = true,
      onExit: (_) => hovered.value = false,
      child: GestureDetector(
        onTap: () {
          ref
              .read(gameHistoryControllerProvider(_gameId).notifier)
              .go(_move.number!);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            _move.san ?? '',
            style: context.appText.algebraic.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _isSelected ? Palette.onPrimary : Palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this._gameState});

  final GameState _gameState;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle(
      style: context.bodySmallTextStyle!.copyWith(color: Colors.white),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Icons.info, color: Colors.white, size: 30),
          Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(
                context.t.game.gameHistory.youPlayPieces(
                  context: SideContext.values.byName(_gameState.ownSide!.name),
                ),
              ),
              if (_gameState.currentSide == _gameState.ownSide)
                Text(context.t.game.gameHistory.itsYourTurn),
            ],
          ),
        ],
      ),
    );
  }
}
