import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';

/// Game variants in the order every picker lists them (classic first, then the
/// popular variants).
const gameVariantsInPickerOrder = [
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

/// The variant picker: a closed row naming the current variant and describing
/// it, expanding into the full list.
///
/// Open/closed is the widget's own business — a host only says which variant is
/// chosen and hears back when that changes.
class GameVariantSelect extends HookWidget {
  const GameVariantSelect({
    super.key,
    required this._variant,
    required this._onSelect,
    this._variants = gameVariantsInPickerOrder,
  });

  final GameVariant _variant;
  final void Function(GameVariant) _onSelect;
  final List<GameVariant> _variants;

  @override
  Widget build(BuildContext context) {
    final isOpen = useState(false);

    void select(GameVariant value) {
      isOpen.value = false;

      _onSelect(value);
    }

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        GestureDetector(
          onTap: () => isOpen.value = !isOpen.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isOpen.value ? Palette.navy1 : Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: isOpen.value ? Palette.lineStrong : Palette.line,
              ),
            ),
            child: Row(
              children: [
                GlyphBadge(
                  glyph: GameVariantIcon(
                    variant: _variant,
                    size: 18,
                    color: _variant.color,
                  ),
                  boxSize: 34,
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
                  turns: isOpen.value ? .5 : 0,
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
        if (isOpen.value)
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
                  for (final v in _variants)
                    _VariantOption(
                      variant: v,
                      isSelected: _variant == v,
                      onTap: () => select(v),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _VariantOption extends StatelessWidget {
  const _VariantOption({
    required this._variant,
    required this._isSelected,
    required this._onTap,
  });

  final GameVariant _variant;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill12 : null,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
        ),
        child: Row(
          children: [
            GlyphBadge(
              glyph: GameVariantIcon(
                variant: _variant,
                size: 17,
                color: _variant.color,
              ),
              boxSize: 30,
              background: _isSelected ? Palette.yellowFill20 : Palette.navy3,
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
            if (_isSelected)
              Icon(Icons.check_rounded, size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}
