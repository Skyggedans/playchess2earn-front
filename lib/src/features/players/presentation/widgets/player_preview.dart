import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

final _decimal = NumberFormat.decimalPattern();

/// Everything a row already knows about a player, laid out to be read rather
/// than scanned.
///
/// Shared by the hover card and the detail panel: the two differ in where they
/// sit and what surrounds them, never in what they say about the player. No new
/// endpoint is involved — every figure here is already on the row's [Player].
class PlayerPreview extends StatelessWidget {
  const PlayerPreview({super.key, required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final t = context.t.players.preview;
    final board = context.t.players.board;
    final total = player.wins + player.draws + player.losses;

    // The preview has no dot of its own — only the line of text — so it takes
    // the label colour, which for idle is faint rather than the dot's olive.
    final (statusLabel, labelColor) = switch (player.presence) {
      .playing => (board.statusPlaying, Palette.yellow),
      .online => (board.statusOnline, Palette.green),
      .idle => (board.statusIdle, Palette.inkFaint),
      .offline => (board.statusOffline, Palette.inkFaint),
    };

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          crossAxisAlignment: .start,
          children: [
            TileAvatar(
              name: player.nickname,
              imageUrl: player.avatarUrl,
              size: 44,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Row(
                    mainAxisSize: .min,
                    children: [
                      Flexible(
                        child: Text(
                          player.nickname,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyBold,
                        ),
                      ),
                      if (player.title != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          player.title!,
                          style: AppText.label.copyWith(
                            fontSize: 10,
                            color: Palette.yellow,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      statusLabel,
                      if (player.joinedAt != null)
                        t.joined(year: player.joinedAt!.year),
                    ].join(' · '),
                    style: AppText.statusLabel.copyWith(color: labelColor),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Figure(
                label: t.rating,
                value: player.rating?.toString() ?? '—',
                note: player.rating == null ? t.noRating : null,
                trend: player.trend,
              ),
            ),
            Expanded(
              child: _Figure(label: t.winRate, value: '${player.winPct}%'),
            ),
            Expanded(
              child: _Figure(
                label: t.games,
                value: _decimal.format(player.games),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Tally(label: t.wins, value: player.wins),
            ),
            Expanded(
              child: _Tally(label: t.draws, value: player.draws),
            ),
            Expanded(
              child: _Tally(label: t.losses, value: player.losses),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          t.recentForm.toUpperCase(),
          style: AppText.label.copyWith(fontSize: 10, color: Palette.inkFaint),
        ),
        const SizedBox(height: 8),
        // Only the streak here: the win rate, the games count and the W/D/L
        // tallies are already the three figures above, and `FormCell` would
        // repeat all of them.
        if (total == 0 || player.streak.isEmpty)
          Text(t.noForm, style: AppText.caption.copyWith(color: Palette.inkDim))
        else
          Align(
            alignment: .centerLeft,
            child: StreakChips(streak: player.streak),
          ),
      ],
    );
  }
}

/// One headline figure with its label, and an optional rating trend beside it.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    this.note,
    this.trend,
  });

  final String label;
  final String value;
  final String? note;
  final int? trend;

  @override
  Widget build(BuildContext context) {
    final delta = trend ?? 0;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          label.toUpperCase(),
          style: AppText.label.copyWith(fontSize: 10, color: Palette.inkFaint),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: .min,
          children: [
            // Flexible: three columns share the card's width, and a four-digit
            // games count beside a rating trend is right at the edge of one.
            Flexible(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodyBold,
              ),
            ),
            if (delta != 0) ...[
              const SizedBox(width: 5),
              Text(
                delta > 0 ? '+$delta' : '$delta',
                style: AppText.caption.copyWith(
                  color: delta > 0 ? Palette.green : Palette.red,
                ),
              ),
            ],
          ],
        ),
        if (note != null) ...[
          const SizedBox(height: 2),
          Text(
            note!,
            style: AppText.caption.copyWith(
              fontSize: 11,
              color: Palette.inkFaint,
            ),
          ),
        ],
      ],
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          label.toUpperCase(),
          style: AppText.label.copyWith(fontSize: 10, color: Palette.inkFaint),
        ),
        const SizedBox(height: 4),
        Text('$value', style: AppText.bodyStrong),
      ],
    );
  }
}
