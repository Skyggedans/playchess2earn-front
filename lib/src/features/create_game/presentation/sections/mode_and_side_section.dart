import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/game_variant_select.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The variant picker beside the side picker. Both read from the draft
/// (`variant`, `side`) and write back through [onGameUpdated].
class ModeAndSideSection extends StatelessWidget {
  const ModeAndSideSection({
    super.key,
    required this._game,
    required this._onGameUpdated,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final typeSelect = GameVariantSelect(
      variant: _game.variant,
      onSelect: (value) => _onGameUpdated(_game.copyWith(variant: value)),
    );

    final sidePicker = _SidePicker(
      side: _game.side,
      onChanged: (s) => _onGameUpdated(_game.copyWith(side: s)),
    );

    // On a small phone the side picker drops under the type selector, as in
    // the mockup. Side by side, the type name had barely a character's width
    // and wrapped one letter per line.
    //
    // The window, not the area, decides this one: the form is ~330px wide
    // both as a phone's full-width card and as the desktop's side rail, so
    // its own room cannot tell the two apart — only the device can.
    final isTinyPhone =
        MediaQuery.sizeOf(context).width <= Breakpoints.tinyPhone;

    if (isTinyPhone) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          FieldLabel(context.t.home.cg.gameType),
          typeSelect,
          const SizedBox(height: 12),
          FieldLabel(context.t.home.cg.side),
          sidePicker,
        ],
      );
    }

    // One row, one height. Each box used to be as tall as its own content — a
    // two-line variant name against three discs — so the side box ended a few
    // pixels above the type box. The type box sets the row's height and the
    // side box fills it.
    //
    // A table rather than an `IntrinsicHeight` row: the type box measures its
    // own width to keep the variant name from breaking mid-word (EG-886), and
    // a widget that does cannot answer an intrinsic-height query. The side
    // column is as wide as the discs, the type column takes the rest.
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(),
        1: FixedColumnWidth(10),
        2: IntrinsicColumnWidth(),
      },
      children: [
        TableRow(
          children: [
            FieldLabel(context.t.home.cg.gameType),
            const SizedBox.shrink(),
            FieldLabel(context.t.home.cg.side),
          ],
        ),
        TableRow(
          children: [
            typeSelect,
            const SizedBox.shrink(),
            TableCell(verticalAlignment: .fill, child: sidePicker),
          ],
        ),
      ],
    );
  }
}

class _SidePicker extends StatelessWidget {
  const _SidePicker({required this._side, required this._onChanged});

  final GameSideSelection _side;
  final void Function(GameSideSelection) _onChanged;

  bool _isTiny(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= Breakpoints.tinyPhone;

  @override
  Widget build(BuildContext context) {
    final isTiny = _isTiny(context);

    return Container(
      key: const ValueKey('create-game-side'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      alignment: .center,
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      // `.cg-side { justify-content: space-between }` at ≤460
      // (`design/homepage.css:724`). Below that rung the picker drops under the
      // type selector and takes the whole width, and a `min` row left the three
      // discs packed against the left edge of an otherwise empty box.
      child: Row(
        mainAxisSize: isTiny ? .max : .min,
        mainAxisAlignment: isTiny ? .spaceBetween : .start,
        spacing: 5,
        children: [
          for (final s in const [
            GameSideSelection.white,
            GameSideSelection.random,
            GameSideSelection.black,
          ])
            _SideDisc(
              side: s,
              selected: _side == s,
              onTap: () => _onChanged(s),
            ),
        ],
      ),
    );
  }
}

class _SideDisc extends StatelessWidget {
  const _SideDisc({
    required this._side,
    required this._selected,
    required this._onTap,
  });

  final GameSideSelection _side;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill14 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(
            color: _selected ? Palette.yellow : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _side == .random
                  ? const LinearGradient(
                      colors: [Palette.pieceWhite, Palette.pieceBlack],
                      stops: [.5, .5],
                    )
                  : null,
              color: _side == .white
                  ? Palette.pieceWhite
                  : _side == .black
                  ? Palette.pieceBlack
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
