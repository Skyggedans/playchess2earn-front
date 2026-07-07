import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

/// The board-theme picker: one tile per curated `ChessBoardTheme`, each showing
/// that theme's real chessground board (solid checker or texture image), the
/// selected one ringed in gold.
class BoardThemePicker extends StatelessWidget {
  const BoardThemePicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final ChessBoardTheme selected;
  final ValueChanged<ChessBoardTheme> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      children: ChessBoardTheme.values
          .map(
            (theme) => _ThemeTile(
              theme: theme,
              isSelected: theme == selected,
              onTap: () => onSelect(theme),
            ),
          )
          .toList(),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.theme,
    required this.isSelected,
    required this.onTap,
  });

  final ChessBoardTheme theme;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The scheme's own board-background widget renders the real theme — a solid
    // checker for solid themes and the actual texture for image-backed ones
    // (wood, marble, maple, purple).
    final background = theme.colorScheme.background;

    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: .min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 56,
              height: 56,
              clipBehavior: .antiAlias,
              decoration: BoxDecoration(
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
              child: background,
            ),
            const SizedBox(height: 5),
            Text(
              theme.label,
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
