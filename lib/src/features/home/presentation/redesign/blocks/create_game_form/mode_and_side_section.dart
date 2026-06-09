import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/shared.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/shared.dart';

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
    final mode = modeKeyOf(game.variant);

    void selectMode(String key) {
      open.value = false;

      onGameUpdated(game.copyWith(variant: variantOf(key)));
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              FieldLabel(context.t.home.cg.gameType),
              _ModeSelect(mode: mode, open: open, onSelect: selectMode),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: .start,
          children: [
            FieldLabel(context.t.home.cg.side),
            _SidePicker(
              color: colorOf(game.side),
              onChanged: (key) =>
                  onGameUpdated(game.copyWith(side: sideOf(key))),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeSelect extends StatelessWidget {
  const _ModeSelect({
    required this.mode,
    required this.open,
    required this.onSelect,
  });

  final String mode;
  final ValueNotifier<bool> open;
  final void Function(String) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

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
                  icon: homeIcon('board'),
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
                      Text(
                        homeModeLabel(context, mode),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Palette.ink,
                        ),
                      ),
                      Text(
                        modeDesc(l10n, mode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.inkDim,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: open.value ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    homeIcon('caret'),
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
                  for (final key in modeKeys)
                    _ModeOption(
                      modeKey: key,
                      selected: mode == key,
                      onTap: () => onSelect(key),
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
    required this.modeKey,
    required this.selected,
    required this.onTap,
  });

  final String modeKey;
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
              icon: homeIcon('board'),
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
                    homeModeLabel(context, modeKey),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Palette.ink,
                    ),
                  ),
                  Text(
                    modeDesc(context.t, modeKey),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Palette.inkDim,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(homeIcon('check'), size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}

class _SidePicker extends StatelessWidget {
  const _SidePicker({required this.color, required this.onChanged});

  final String color;
  final void Function(String) onChanged;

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
        children: [
          for (final s in ['w', 'rand', 'b']) ...[
            if (s != 'w') const SizedBox(width: 5),
            _SideDisc(
              sideKey: s,
              selected: color == s,
              onTap: () => onChanged(s),
            ),
          ],
        ],
      ),
    );
  }
}

class _SideDisc extends StatelessWidget {
  const _SideDisc({
    required this.sideKey,
    required this.selected,
    required this.onTap,
  });

  final String sideKey;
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
              gradient: sideKey == 'rand'
                  ? const LinearGradient(
                      colors: [Color(0xFFF3ECDD), Color(0xFF14183A)],
                      stops: [.5, .5],
                    )
                  : null,
              color: sideKey == 'w'
                  ? const Color(0xFFF3ECDD)
                  : sideKey == 'b'
                  ? const Color(0xFF14183A)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
