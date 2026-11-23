import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/sortable_header_label.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_hover_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_type_bar.dart';

/// Fixed widths for the right-hand columns; the Player column flexes to fill the
/// rest, so every row lines up under its header (a CSS-grid-style layout).
const double _rankWidth = 28;
const double _ratingWidth = 82;
const double _formWidth = 160;
const double _earnedWidth = 114;

/// Wider than the design's 148, because the Play column carries one more
/// control than the design's does: the Watch action that took over its row
/// click. Heart (34) + Watch (34) + Challenge (~107) plus their gaps.
const double _playWidth = 188;
const double _gap = 16;

/// Below this table width the "Recent form" column is dropped.
///
/// The design drops it first too, and the number is arithmetic rather than
/// taste: the five other columns and their gaps come to 652, and the identity
/// column needs about 200 before a nickname starts truncating. Where the
/// selected-player panel is open the board is handed 800, which is exactly the
/// case this covers.
const double _formCutoffWidth = 852;

/// The dense, wide-layout leaderboard table: a header row followed by one row
/// per player. [startRank] is the 1-based rank of the first row on the page.
class PlayersTable extends StatelessWidget {
  const PlayersTable({
    super.key,
    required this.players,
    required this.startRank,
    required this.emptyState,
    this.isCompact = false,
  });

  final List<Player> players;
  final int startRank;

  /// What to show under the header when [players] is empty.
  final Widget emptyState;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasForm = constraints.maxWidth >= _formCutoffWidth;

        return Column(
          mainAxisSize: .min,
          children: [
            _TableHeader(hasForm: hasForm),
            // The empty state renders under the header rather than replacing
            // the whole frame, so the columns stay on screen while you widen
            // the filter that emptied them (design `players.jsx` puts
            // `.pl-empty` inside `.pl-table`).
            if (players.isEmpty)
              emptyState
            else
              ...players.indexed.map(
                (entry) => _TableRow(
                  player: entry.$2,
                  rank: startRank + entry.$1,
                  isCompact: isCompact,
                  hasForm: hasForm,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TableHeader extends ConsumerWidget {
  const _TableHeader({required this.hasForm});

  final bool hasForm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = context.t.players.board;
    final sorting = ref.watch(playersSortSelectionProvider);
    final category = ref.watch(playersCategorySelectionProvider);
    final onSort = ref.read(playersSortSelectionProvider.notifier).toggle;

    // With a category picked, the column is that category's rating, and the
    // header says so (design `players-rows.jsx:16`).
    final ratingLabel = category == .all
        ? board.colRating
        : board.colRatingIn(type: categoryLabel(context, category));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          SizedBox(width: _rankWidth, child: _HeaderLabel(board.colRank)),
          Expanded(child: _HeaderLabel(board.colPlayer)),
          const SizedBox(width: _gap),
          SizedBox(
            width: _ratingWidth,
            child: SortableHeaderLabel<PlayersSort>(
              label: ratingLabel,
              field: .rating,
              active: sorting.key,
              isAscending: sorting.isAscending,
              onTap: onSort,
              align: .center,
            ),
          ),
          if (hasForm) ...[
            const SizedBox(width: _gap),
            SizedBox(width: _formWidth, child: _HeaderLabel(board.colForm)),
          ],
          const SizedBox(width: _gap),
          SizedBox(
            width: _earnedWidth,
            child: SortableHeaderLabel<PlayersSort>(
              label: board.colEarned,
              field: .earned,
              active: sorting.key,
              isAscending: sorting.isAscending,
              onTap: onSort,
              align: .end,
            ),
          ),
          const SizedBox(width: _gap),
          SizedBox(
            width: _playWidth,
            child: _HeaderLabel(board.colPlay, align: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _HeaderLabel extends StatelessWidget {
  const _HeaderLabel(this.label, {this.align = TextAlign.start});

  final String label;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      textAlign: align,
      style: AppText.label.copyWith(letterSpacing: .5, color: Palette.inkFaint),
    );
  }
}

class _TableRow extends HookConsumerWidget {
  const _TableRow({
    required this.player,
    required this.rank,
    required this.isCompact,
    required this.hasForm,
  });

  final Player player;
  final int rank;
  final bool isCompact;
  final bool hasForm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Row hover reveals the follow heart (design `.pl-row:hover .ac-icon`).
    final isHovered = useState(false);
    final isSelected = ref.watch(selectedPlayerProvider)?.id == player.id;

    return MouseRegion(
      onEnter: (_) => isHovered.value = true,
      onExit: (_) => isHovered.value = false,
      child: GestureDetector(
        // Tapping the row opens the detail panel; the nickname inside the
        // identity cell is still a link and still wins the hit test, so the
        // two gestures do not compete.
        onTap: () => ref.read(selectedPlayerProvider.notifier).toggle(player),
        behavior: .opaque,
        child: Container(
          // 17 on the left, not 20: the gold hover edge below is always three
          // pixels wide and merely changes colour, so the row never shifts
          // under the pointer the way a border that appears would make it.
          padding: EdgeInsetsDirectional.only(
            start: 17,
            end: 20,
            top: isCompact ? 7 : 12,
            bottom: isCompact ? 7 : 12,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? Palette.yellowFill08
                : isHovered.value
                ? Palette.navy3
                : null,
            border: BorderDirectional(
              bottom: const BorderSide(color: Palette.line),
              // `.pl-row:hover::before` — the mockup's gold left edge, the
              // start edge in a right-to-left language.
              start: BorderSide(
                color: isHovered.value ? Palette.yellow : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: _rankWidth,
                child: Text(
                  '$rank',
                  style: AppText.display.copyWith(
                    fontSize: 15,
                    color: Palette.inkDim,
                  ),
                ),
              ),
              Expanded(
                child: PlayerHoverCard(
                  player: player,
                  child: PlayerIdentityCell(
                    player: player,
                    isCompact: isCompact,
                  ),
                ),
              ),
              const SizedBox(width: _gap),
              SizedBox(
                width: _ratingWidth,
                child: Center(
                  child: RatingCell(rating: player.rating, trend: player.trend),
                ),
              ),
              if (hasForm) ...[
                const SizedBox(width: _gap),
                SizedBox(
                  width: _formWidth,
                  child: FormCell(player: player, isCompact: isCompact),
                ),
              ],
              const SizedBox(width: _gap),
              SizedBox(
                width: _earnedWidth,
                child: EarnedCell(
                  earned: player.earned,
                  avgStake: player.avgStake,
                  isCompact: isCompact,
                ),
              ),
              const SizedBox(width: _gap),
              SizedBox(
                width: _playWidth,
                child: PlayerActions(
                  player: player,
                  isRowHovered: isHovered.value,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
