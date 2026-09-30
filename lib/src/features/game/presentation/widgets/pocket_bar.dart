import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/piece_role_extensions.dart';

/// The roles a crazyhouse hand can hold, in the order its row shows them.
const pocketRoles = <PieceRole>[.pawn, .knight, .bishop, .rook, .queen];

/// How much of a board square a slot of the hand takes.
const pocketSlotScale = 0.8;

/// One side's pieces in hand beside the board: crazyhouse's captures, waiting
/// to be dropped. A slot per role with its count; a slot the hand holds none
/// of stays in place, faded, so the row never shifts as pieces come and go.
///
/// With [onSelect] set the row is the player's own on a live board: a piece is
/// dragged onto a square — the board's drop targets take it, or register a
/// premove out of turn — or tapped to be chosen for the next square tapped,
/// and [selected] is that choice. Without it the row only shows.
class PocketBar extends StatelessWidget {
  const PocketBar({
    super.key,
    required this._side,
    required this._pockets,
    required this._pieceAssets,
    required this._squareSize,
    this._selected,
    this._onSelect,
  });

  final dc.Side _side;
  final IMap<Piece, int> _pockets;
  final cg.PieceAssets _pieceAssets;

  /// The board's square: a dragged piece is shown at this size, a slot at
  /// [pocketSlotScale] of it.
  final double _squareSize;
  final PieceRole? _selected;
  final ValueChanged<PieceRole?>? _onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.pocket;
    final onSelect = _onSelect;

    return Semantics(
      container: true,
      label: _side == .white ? l10n.white : l10n.black,
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final role in pocketRoles)
            _PocketSlot(
              key: E2eKeys.pocketSlot(_side.name, role.name),
              side: _side,
              role: role,
              count: _pockets[role.pieceFor(_side)] ?? 0,
              pieceAssets: _pieceAssets,
              squareSize: _squareSize,
              isSelected: role == _selected,
              onTap: onSelect == null
                  ? null
                  : () => onSelect(role == _selected ? null : role),
              // A drag goes where it is dropped; a choice left standing
              // would catch that drop on the board.
              onDragStarted: onSelect == null || _selected == null
                  ? null
                  : () => onSelect(null),
            ),
        ],
      ),
    );
  }
}

class _PocketSlot extends StatelessWidget {
  const _PocketSlot({
    super.key,
    required this.side,
    required this.role,
    required this.count,
    required this.pieceAssets,
    required this.squareSize,
    required this.isSelected,
    this.onTap,
    this.onDragStarted,
  });

  final dc.Side side;
  final PieceRole role;
  final int count;
  final cg.PieceAssets pieceAssets;
  final double squareSize;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onDragStarted;

  @override
  Widget build(BuildContext context) {
    final piece = dc.Piece(color: side, role: role.boardRole);
    final size = squareSize * pocketSlotScale;
    final image = pieceAssets[piece.kind]!;
    final onTap = this.onTap;
    final isEmpty = count == 0;

    final slot = Semantics(
      label: context.t.game.pocket.slot(
        piece: _name(context, role),
        count: count,
      ),
      button: onTap != null && !isEmpty,
      selected: isSelected,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill20 : null,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: isSelected ? Palette.yellow : Colors.transparent,
          ),
        ),
        child: Stack(
          clipBehavior: .none,
          children: [
            Opacity(
              opacity: isEmpty ? 0.25 : 1,
              child: Image(image: image, width: size, height: size),
            ),
            if (!isEmpty)
              Positioned(
                top: 0,
                right: 0,
                child: _CountBadge(
                  key: E2eKeys.pocketCount(side.name, role.name),
                  count: count,
                ),
              ),
          ],
        ),
      ),
    );

    if (onTap == null || isEmpty) return slot;

    return Draggable<dc.Piece>(
      data: piece,
      onDragStarted: onDragStarted,
      // The piece under the finger, the size it will have on the board: the
      // board's drop target is the square under the pointer.
      dragAnchorStrategy: (_, _, _) => Offset(squareSize / 2, squareSize / 2),
      feedback: Image(image: image, width: squareSize, height: squareSize),
      childWhenDragging: Opacity(opacity: 0.4, child: slot),
      child: GestureDetector(onTap: onTap, child: slot),
    );
  }

  String _name(BuildContext context, PieceRole role) {
    final pieces = context.t.game.pocket.pieces;

    return switch (role) {
      .pawn => pieces.pawn,
      .knight => pieces.knight,
      .bishop => pieces.bishop,
      .rook => pieces.rook,
      .queen || .king => pieces.queen,
    };
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.yellow,
        borderRadius: AppRadii.brSm,
      ),
      child: Text('$count', style: AppText.badge),
    );
  }
}
