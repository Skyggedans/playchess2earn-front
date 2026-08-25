import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';

/// Game variants in the order the picker lists them (classic first, then the
/// popular variants).
const _modeVariants = [
  GameVariant.classic,
  GameVariant.crazyHouse,
  GameVariant.chess960,
  GameVariant.kingOfTheHill,
  GameVariant.threeCheck,
  GameVariant.atomic,
  GameVariant.antiChess,
  GameVariant.horde,
  GameVariant.racingKings,
];

/// Game-variant selector (an expandable list) beside the side picker. Both read
/// from the draft (`variant`, `side`) and write back through [onGameUpdated];
/// only the open/closed state of the variant list is local.
class ModeAndSideSection extends HookWidget {
  const ModeAndSideSection({
    super.key,
    required this._game,
    required this._onGameUpdated,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final open = useState(false);
    final variant = _game.variant;

    void selectMode(GameVariant value) {
      open.value = false;

      _onGameUpdated(_game.copyWith(variant: value));
    }

    final type = Column(
      crossAxisAlignment: .start,
      children: [
        FieldLabel(context.t.home.cg.gameType),
        _ModeSelect(variant: variant, open: open, onSelect: selectMode),
      ],
    );

    final side = Column(
      crossAxisAlignment: .start,
      children: [
        FieldLabel(context.t.home.cg.side),
        _SidePicker(
          side: _game.side,
          onChanged: (s) => _onGameUpdated(_game.copyWith(side: s)),
        ),
      ],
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
        children: [type, const SizedBox(height: 12), side],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(child: type),
        const SizedBox(width: 10),
        side,
      ],
    );
  }
}

class _ModeSelect extends StatelessWidget {
  const _ModeSelect({
    required this._variant,
    required this._open,
    required this._onSelect,
  });

  final GameVariant _variant;
  final ValueNotifier<bool> _open;
  final void Function(GameVariant) _onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        GestureDetector(
          onTap: () => _open.value = !_open.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _open.value ? Palette.navy1 : Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: _open.value ? Palette.lineStrong : Palette.line,
              ),
            ),
            child: Row(
              children: [
                GlyphBadge(
                  icon: Icons.grid_view_rounded,
                  boxSize: 34,
                  iconSize: 18,
                  radius: const BorderRadius.all(Radius.circular(9)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(_variant.label(context), style: AppText.bodyStrong),
                      Text(
                        _variant.description(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open.value ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: Palette.yellow,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_open.value)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(maxHeight: 304),
            decoration: BoxDecoration(
              color: Palette.navy1,
              borderRadius: AppRadii.brMd,
              border: Border.all(color: Palette.lineStrong),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: .min,
                children: [
                  for (final v in _modeVariants)
                    _ModeOption(
                      variant: v,
                      selected: _variant == v,
                      onTap: () => _onSelect(v),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this._variant,
    required this._selected,
    required this._onTap,
  });

  final GameVariant _variant;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill12 : null,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
        ),
        child: Row(
          children: [
            GlyphBadge(
              icon: Icons.grid_view_rounded,
              boxSize: 30,
              iconSize: 17,
              background: _selected ? Palette.yellowFill20 : Palette.navy3,
              radius: const BorderRadius.all(Radius.circular(8)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    _variant.label(context),
                    style: AppText.captionStrong.copyWith(fontSize: 13.5),
                  ),
                  Text(
                    _variant.description(context),
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            if (_selected)
              Icon(Icons.check_rounded, size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}

class _SidePicker extends StatelessWidget {
  const _SidePicker({required this._side, required this._onChanged});

  final GameSideSelection _side;
  final void Function(GameSideSelection) _onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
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
