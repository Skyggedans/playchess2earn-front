import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final open = useState(false);
    final variant = game.variant;

    void selectMode(GameVariant value) {
      open.value = false;

      onGameUpdated(game.copyWith(variant: value));
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              FieldLabel(context.t.home.cg.gameType),
              _ModeSelect(variant: variant, open: open, onSelect: selectMode),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: .start,
          children: [
            FieldLabel(context.t.home.cg.side),
            _SidePicker(
              side: game.side,
              onChanged: (s) => onGameUpdated(game.copyWith(side: s)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeSelect extends StatelessWidget {
  const _ModeSelect({
    required this.variant,
    required this.open,
    required this.onSelect,
  });

  final GameVariant variant;
  final ValueNotifier<bool> open;
  final void Function(GameVariant) onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        GestureDetector(
          onTap: () => open.value = !open.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: open.value ? Palette.navy1 : Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: open.value ? Palette.lineStrong : Palette.line,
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
                      Text(variant.label(context), style: AppText.bodyStrong),
                      Text(
                        variant.description(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: open.value ? .5 : 0,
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
        if (open.value)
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
                      selected: variant == v,
                      onTap: () => onSelect(v),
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
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final GameVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill12 : null,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
        ),
        child: Row(
          children: [
            GlyphBadge(
              icon: Icons.grid_view_rounded,
              boxSize: 30,
              iconSize: 17,
              background: selected ? Palette.yellowFill20 : Palette.navy3,
              radius: const BorderRadius.all(Radius.circular(8)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    variant.label(context),
                    style: AppText.captionStrong.copyWith(fontSize: 13.5),
                  ),
                  Text(
                    variant.description(context),
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_rounded, size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}

class _SidePicker extends StatelessWidget {
  const _SidePicker({required this.side, required this.onChanged});

  final GameSideSelection side;
  final void Function(GameSideSelection) onChanged;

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
            _SideDisc(side: s, selected: side == s, onTap: () => onChanged(s)),
        ],
      ),
    );
  }
}

class _SideDisc extends StatelessWidget {
  const _SideDisc({
    required this.side,
    required this.selected,
    required this.onTap,
  });

  final GameSideSelection side;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill14 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(
            color: selected ? Palette.yellow : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: side == .random
                  ? const LinearGradient(
                      colors: [Color(0xFFF3ECDD), Color(0xFF14183A)],
                      stops: [.5, .5],
                    )
                  : null,
              color: side == .white
                  ? const Color(0xFFF3ECDD)
                  : side == .black
                  ? const Color(0xFF14183A)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
