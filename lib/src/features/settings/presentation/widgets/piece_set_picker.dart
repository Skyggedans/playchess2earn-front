import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

/// The piece-set picker: one tile per curated `ChessPieceSet`, each showing two
/// real chessground pieces, the selected one ringed in gold.
class PieceSetPicker extends StatelessWidget {
  const PieceSetPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final ChessPieceSet selected;
  final ValueChanged<ChessPieceSet> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      children: ChessPieceSet.values
          .map(
            (set) => _PieceTile(
              set: set,
              isSelected: set == selected,
              onTap: () => onSelect(set),
            ),
          )
          .toList(),
    );
  }
}

class _PieceTile extends StatelessWidget {
  const _PieceTile({
    required this.set,
    required this.isSelected,
    required this.onTap,
  });

  final ChessPieceSet set;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final assets = set.assets;

    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: .min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 64,
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
              decoration: BoxDecoration(
                color: Palette.navy1,
                borderRadius: AppRadii.brMd,
                border: Border.all(
                  color: isSelected ? Palette.yellow : Palette.line,
                  width: 2,
                ),
                boxShadow: isSelected
                    ? const [
                        BoxShadow(color: Palette.yellowGlow, blurRadius: 12),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: .center,
                children: [
                  Expanded(
                    child: Image(
                      image: assets[dc.PieceKind.whiteKnight]!,
                      fit: .contain,
                    ),
                  ),
                  Expanded(
                    child: Image(
                      image: assets[dc.PieceKind.blackBishop]!,
                      fit: .contain,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              set.label,
              style: AppText.caption.copyWith(
                color: isSelected ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
