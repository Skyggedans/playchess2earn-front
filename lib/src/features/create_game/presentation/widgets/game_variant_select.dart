import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/dialogs/game_variant_picker_dialog.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/whole_words_text.dart';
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

/// The variant picker's closed face: the current variant and how many others
/// there are to choose from, opening the full picker on a tap — a panel of
/// cards on a wide screen, a bottom sheet on a phone (EG-886).
///
/// It used to unfold an inline list under itself, which in the create form's
/// narrow column showed four variants of nine with no hint of the rest, broke
/// the names mid-word and stretched the Side box beside it.
///
/// A host only says which variant is chosen and hears back when that changes.
class GameVariantSelect extends StatelessWidget {
  const GameVariantSelect({
    super.key,
    required this._variant,
    required this._onSelect,
    this._variants = gameVariantsInPickerOrder,
  });

  final GameVariant _variant;
  final void Function(GameVariant) _onSelect;
  final List<GameVariant> _variants;

  Future<void> _open(BuildContext context) async {
    final picked = await showGameVariantPicker(
      context,
      selected: _variant,
      variants: _variants,
    );

    if (picked == null || picked == _variant) return;

    _onSelect(picked);
  }

  @override
  Widget build(BuildContext context) {
    final others = _variants.where((variant) => variant != _variant).length;

    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: E2eKeys.gameVariantSelect,
          behavior: .opaque,
          onTap: () => _open(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(color: Palette.line),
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
                      WholeWordsText(
                        _variant.label(context),
                        style: AppText.bodyStrong,
                      ),
                      Text(
                        context.t.home.cg.moreVariants(n: others),
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Palette.yellow,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
