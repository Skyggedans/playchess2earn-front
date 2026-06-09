import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/shared.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/shared.dart';

/// Fair-play capture toggle (off / full recording). Maps the draft's
/// `recordable` flag to the two options and back through [onGameUpdated].
class FairPlaySection extends StatelessWidget {
  const FairPlaySection({
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final recordable = game.recordable;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Icon(homeIcon('shield'), size: 14, color: Palette.yellow),
            const SizedBox(width: 7),
            FieldLabel(context.t.home.cg.fairPlay, padded: false),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              flex: 1,
              child: _FpOption(
                name: 'Off',
                sub: 'No recording',
                selected: !recordable,
                onTap: () => onGameUpdated(game.copyWith(recordable: false)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 17,
              child: _FpOption(
                name: 'Full',
                sub: 'Cam · screen · mic',
                recBadge: true,
                selected: recordable,
                onTap: () => onGameUpdated(game.copyWith(recordable: true)),
              ),
            ),
          ],
        ),
        if (recordable) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: const BorderRadius.all(Radius.circular(11)),
              border: Border.all(color: Palette.line),
            ),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                Icon(homeIcon('shield'), size: 13, color: Palette.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.t.home.cg.fairPlayNote,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Palette.inkDim,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FpOption extends StatelessWidget {
  const _FpOption({
    required this.name,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.recBadge = false,
  });

  final String name;
  final String sub;
  final bool selected;
  final VoidCallback onTap;
  final bool recBadge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill08 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: selected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Palette.ink,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sub,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Palette.inkFaint),
              ),
            ),
            if (recBadge)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: Palette.yellow,
                  borderRadius: BorderRadius.all(Radius.circular(5)),
                ),
                child: Text(
                  context.t.home.cg.rec.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                    color: Palette.onPrimary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
