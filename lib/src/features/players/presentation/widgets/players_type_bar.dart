import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';

/// The rating-type button bar: All + variants + speeds, single-select. Re-sorts
/// the leaderboard by the player's rating in the chosen variant/speed (highest
/// first); "All" sorts by overall rating. Uses the app-wide variant/speed icons.
class PlayersTypeBar extends ConsumerWidget {
  const PlayersTypeBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(playersCategorySelectionProvider);
    final notifier = ref.read(playersCategorySelectionProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Row(
        children: [
          for (final category in PlayerCategory.values) ...[
            if (category != PlayerCategory.values.first)
              const SizedBox(width: 8),
            _TypeChip(
              category: category,
              isSelected: category == selected,
              onTap: () => notifier.select(category),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final PlayerCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            _CategoryIcon(category: category),
            const SizedBox(width: 8),
            Text(
              categoryLabel(context, category),
              style: AppText.bodyStrong.copyWith(
                color: isSelected ? Palette.yellow : Palette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The chip's label for [category] — shared, because the table header borrows it
/// to say "Blitz rating" when the bar is not on "All".
String categoryLabel(BuildContext context, PlayerCategory category) {
  final c = context.t.players.categories;

  return switch (category) {
    .all => c.all,
    .classic => c.classic,
    .crazyhouse => c.crazyhouse,
    .chess960 => c.chess960,
    .bullet => c.bullet,
    .blitz => c.blitz,
    .rapid => c.rapid,
  };
}

/// The app-wide variant / speed icon for a category (grid glyph for "All").
class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final PlayerCategory category;

  static const _size = 16.0;

  @override
  Widget build(BuildContext context) {
    final variant = category.variant;
    final speed = category.speed;

    if (variant != null) {
      return GameVariantIcon(
        variant: variant,
        color: Palette.yellow,
        size: _size,
      );
    }

    if (speed != null) {
      return GameSpeedIcon(speed: speed, color: Palette.yellow, size: _size);
    }

    return const Icon(
      Icons.grid_view_rounded,
      size: _size,
      color: Palette.yellow,
    );
  }
}
