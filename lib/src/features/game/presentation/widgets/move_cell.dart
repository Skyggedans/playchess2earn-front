import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/move_time.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/piece_icon.dart';

/// `mv` — a clickable half-move; the current one is gold on dark. Hover is
/// tracked manually: an InkWell hover overlay keeps its colour from the
/// moment the pointer entered, so it would keep painting the dark highlight
/// over a cell that just became selected.
class MoveCell extends HookConsumerWidget {
  const MoveCell({
    super.key,
    required this._gameId,
    required this._move,
    this._isSelected = false,
    this._isWhite = true,
    this._spent,
    this._isKeptInView = false,
  });

  final String _gameId;
  final Move _move;
  final bool _isSelected;

  /// Whose move it is, for the colour of the figurine.
  final bool _isWhite;

  /// How long the move took, written faintly at the cell's far edge; null
  /// where it is not known and in the one-line strip, which has no room.
  final Duration? _spent;

  /// Whether the cell scrolls itself into view when it becomes the move on
  /// the board, so stepping through a long game never walks off the list.
  final bool _isKeptInView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hovered = useState(false);

    useEffect(() {
      if (!_isSelected || !_isKeptInView) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: const Duration(milliseconds: 120),
        );
      });

      return null;
    }, [_isSelected]);

    final san = _move.san ?? '';
    final letter = sanPieceLetter(san);
    final foreground = _isSelected ? Palette.onPrimary : Palette.ink;

    final notation = Text(
      // A figurine stands for the piece's letter, so the letter goes.
      letter == null ? san : san.substring(1),
      style: context.appText.algebraic.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    );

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
          child: Row(
            mainAxisSize: .min,
            children: [
              if (letter != null) ...[
                PieceIcon(
                  piece: _figurine(letter, isWhite: _isWhite),
                  size: 13,
                  // On the gold of the selected cell both colours would
                  // wash out, so the figurine takes the text's.
                  whiteColor: _isSelected ? foreground : null,
                  blackColor: _isSelected ? foreground : Palette.inkDim,
                ),
                const SizedBox(width: 2),
              ],
              Flexible(child: notation),
              if (_spent case final spent?) ...[
                const Spacer(),
                Text(
                  formatMoveTime(spent),
                  style: AppText.statusLabel.copyWith(
                    fontSize: 10.5,
                    color: _isSelected ? foreground : Palette.inkFaint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Piece _figurine(String letter, {required bool isWhite}) => switch (letter) {
  'K' => isWhite ? .whiteKing : .blackKing,
  'Q' => isWhite ? .whiteQueen : .blackQueen,
  'R' => isWhite ? .whiteRook : .blackRook,
  'B' => isWhite ? .whiteBishop : .blackBishop,
  _ => isWhite ? .whiteKnight : .blackKnight,
};
