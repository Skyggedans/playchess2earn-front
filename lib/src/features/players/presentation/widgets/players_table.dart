import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_hover_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';

/// Fixed widths for the right-hand columns; the Player column flexes to fill the
/// rest, so every row lines up under its header (a CSS-grid-style layout).
const double _rankWidth = 28;
const double _ratingWidth = 82;
const double _formWidth = 160;
const double _playWidth = 140;
const double _gap = 16;

/// The dense, wide-layout leaderboard table: a header row followed by one row
/// per player. [startRank] is the 1-based rank of the first row on the page.
class PlayersTable extends StatelessWidget {
  const PlayersTable({
    super.key,
    required this.players,
    required this.startRank,
    this.isCompact = false,
  });

  final List<Player> players;
  final int startRank;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        const _TableHeader(),
        ...players.indexed.map(
          (entry) => _TableRow(
            player: entry.$2,
            rank: startRank + entry.$1,
            isCompact: isCompact,
          ),
        ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;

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
            child: _HeaderLabel(board.colRating, align: TextAlign.center),
          ),
          const SizedBox(width: _gap),
          SizedBox(width: _formWidth, child: _HeaderLabel(board.colForm)),
          const SizedBox(width: _gap),
          SizedBox(
            width: _playWidth,
            child: _HeaderLabel(board.colPlay, align: TextAlign.right),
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
  });

  final Player player;
  final int rank;
  final bool isCompact;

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
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: isCompact ? 7 : 12,
          ),
          decoration: BoxDecoration(
            color: isSelected ? Palette.yellowFill08 : null,
            border: const Border(bottom: BorderSide(color: Palette.line)),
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
              const SizedBox(width: _gap),
              SizedBox(
                width: _formWidth,
                child: FormCell(player: player, isCompact: isCompact),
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
