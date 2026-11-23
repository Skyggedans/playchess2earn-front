import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

/// The board's order as a full-width dropdown, at the top of the filter rail
/// under its own "Sort by" label, styled like the project's other popup menus
/// (navy card, hairline border, gold-highlighted current choice).
///
/// It sits in the rail rather than beside the search because the rail is where
/// everything that shapes the list lives; the sortable column headers stay as
/// the quick way to flip a direction.
class PlayersSortControl extends ConsumerWidget {
  const PlayersSortControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = context.t.players.board;
    final sorting = ref.watch(playersSortSelectionProvider);

    String labelFor(PlayersSort key) => switch (key) {
      .earned => board.sortEarned,
      .rating => board.sortRating,
      .winPct => board.sortWinPct,
      .games => board.sortGames,
      .joined => board.sortNewest,
    };

    return PopupMenuButton<PlayersSort>(
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brMd,
        side: const BorderSide(color: Palette.line),
      ),
      initialValue: sorting.key,
      // Picking from the list always means "most first"; only a header click
      // asks for ascending.
      onSelected: (key) =>
          ref.read(playersSortSelectionProvider.notifier).select(key),
      itemBuilder: (context) => [
        for (final option in PlayersSort.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                Text(
                  labelFor(option),
                  style: AppText.bodyStrong.copyWith(
                    color: option == sorting.key ? Palette.yellow : Palette.ink,
                  ),
                ),
                if (option == sorting.key) ...[
                  const Spacer(),
                  const Icon(Icons.check, size: 16, color: Palette.yellow),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                labelFor(sorting.key),
                maxLines: 1,
                overflow: .ellipsis,
                style: AppText.bodyStrong.copyWith(color: Palette.yellow),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
    );
  }
}
