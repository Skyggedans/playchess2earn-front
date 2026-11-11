import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/move_time.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_cell.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_score_text.dart';

class HistoryBlock extends HookConsumerWidget {
  const HistoryBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(_gameId));

    // Left and Right step through the game, Home and End jump to its ends
    // (EG-732). Heard for the whole page rather than from a focus of the
    // list's own, which nothing ever gives it; a text field keeps its arrows.
    useEffect(() {
      bool onKey(KeyEvent event) {
        if (event is KeyUpEvent) return false;

        final focused = FocusManager.instance.primaryFocus?.context;

        if (focused?.findAncestorWidgetOfExactType<EditableText>() != null) {
          return false;
        }

        final history = ref.read(
          gameHistoryControllerProvider(_gameId).notifier,
        );

        final step = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowLeft => history.previous,
          LogicalKeyboardKey.arrowRight => history.next,
          LogicalKeyboardKey.home => history.first,
          LogicalKeyboardKey.end => history.last,
          _ => null,
        };

        if (step == null) return false;

        unawaited(step());

        return true;
      }

      HardwareKeyboard.instance.addHandler(onKey);

      return () => HardwareKeyboard.instance.removeHandler(onKey);
    }, [_gameId]);

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: gameStateAsync.maybeWhen(
        data: (gameState) {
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
                                    history: gameState.history.unlock,
                                  ),
                                ),
                            _GameStatus(gameState: gameState),
                          ],
                        ),
                      ),
              ),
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
          _NavButton(
            icon: Icons.cached,
            // Resolved on tap, not captured at build: the provider is
            // autoDispose, so a tear-off taken here goes stale the moment the
            // board that watches it is rebuilt, and the tap throws on a
            // disposed Ref.
            onTap: () =>
                ref.read(boardFlippedProvider(_gameId).notifier).toggle(),
          ),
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
    required this._history,
  });

  final String _gameId;
  final int _index;
  final List<Move> _movePair;

  /// The whole game, for the time each move took: a move is measured from
  /// the ply before it, which may sit in the row above.
  final List<Move> _history;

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
          ..._movePair.indexed.map(
            (cell) => Expanded(
              child: MoveCell(
                gameId: _gameId,
                move: cell.$2,
                isSelected: currentNumber == cell.$2.number,
                // White's move is the row's first.
                isWhite: cell.$1 == 0,
                spent: moveTimeOf(_history, _index * 2 + cell.$1),
                isKeptInView: true,
              ),
            ),
          ),
          if (_movePair.length < 2) const Expanded(child: SizedBox.shrink()),
        ],
      ),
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
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Text(
                  context.t.game.gameHistory.youPlayPieces(
                    context: SideContext.values.byName(
                      _gameState.ownSide!.name,
                    ),
                  ),
                ),
                if (_gameState.currentSide == _gameState.ownSide)
                  Text(context.t.game.gameHistory.itsYourTurn),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
