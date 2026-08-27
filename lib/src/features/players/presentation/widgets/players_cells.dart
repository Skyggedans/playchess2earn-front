import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

final _games = NumberFormat.decimalPattern();

/// Avatar + name (links to the profile) + country / presence line.
class PlayerIdentityCell extends StatelessWidget {
  const PlayerIdentityCell({
    super.key,
    required this.player,
    this.isCompact = false,
  });

  final Player player;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;

    final (statusLabel, statusColor) = switch (player.presence) {
      .playing => (board.statusPlaying, Palette.yellow),
      .online => (board.statusOnline, Palette.green),
      .offline => (board.statusOffline, Palette.inkFaint),
    };

    final hasCountry = player.country != null && player.country!.isNotEmpty;
    final muted = AppText.statusLabel.copyWith(color: Palette.inkFaint);

    return Row(
      children: [
        _StatusAvatar(
          name: player.nickname,
          imageUrl: player.avatarUrl,
          statusColor: statusColor,
          size: isCompact ? 30 : 40,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                mainAxisSize: .min,
                children: [
                  Flexible(
                    child: ProfileLink(
                      nickname: player.nickname,
                      child: Text(
                        player.nickname,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong,
                      ),
                    ),
                  ),
                  if (player.title != null) ...[
                    const SizedBox(width: 6),
                    _TitleBadge(title: player.title!),
                  ],
                  const SizedBox(width: 8),
                  Pill(child: Text(player.rating?.toString() ?? '—')),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  if (hasCountry) ...[
                    _CountryChip(code: player.country!),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: statusLabel,
                            style: AppText.statusLabel.copyWith(
                              color: statusColor,
                            ),
                          ),
                          if (!isCompact && player.joinedAt != null) ...[
                            TextSpan(text: ' · ', style: muted),
                            TextSpan(
                              text: board.memberSince(
                                year: player.joinedAt!.year,
                              ),
                              style: muted,
                            ),
                          ],
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The tile avatar with a presence dot in the bottom-right corner.
class _StatusAvatar extends StatelessWidget {
  const _StatusAvatar({
    required this.name,
    required this.statusColor,
    this.imageUrl,
    this.size = 40,
  });

  final String name;
  final Color statusColor;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dot = size * 0.3;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: .none,
        children: [
          TileAvatar(name: name, imageUrl: imageUrl, size: size),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: statusColor,
                shape: .circle,
                border: Border.all(color: Palette.navy1, width: 2.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The country-code chip shown under the nickname (design `.pc-flag`).
class _CountryChip extends StatelessWidget {
  const _CountryChip({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: Palette.navy4,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Palette.line),
      ),
      child: Text(
        code.toUpperCase(),
        style: AppText.label.copyWith(
          fontSize: 9.5,
          letterSpacing: .3,
          color: Palette.inkDim,
        ),
      ),
    );
  }
}

/// The small gold tier pill (GM/IM/FM/CM) shown next to a player's name.
class _TitleBadge extends StatelessWidget {
  const _TitleBadge({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: const BoxDecoration(
        color: Palette.yellow,
        borderRadius: BorderRadius.all(Radius.circular(5)),
      ),
      child: Text(title, style: AppText.label.copyWith(color: Palette.navy1)),
    );
  }
}

/// The rating value with its recent trend (▲/▼ delta) below, centred. A null
/// [rating] (the player has no rating in the selected category) shows a dash and
/// suppresses the trend, which wouldn't relate to a category they haven't played.
class RatingCell extends StatelessWidget {
  const RatingCell({super.key, required this.rating, required this.trend});

  final int? rating;
  final int trend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        Text(
          rating?.toString() ?? '—',
          style: AppText.display.copyWith(
            fontSize: 18,
            color: rating == null ? Palette.inkFaint : Palette.ink,
          ),
        ),
        if (rating != null && trend != 0) ...[
          const SizedBox(height: 3),
          _TrendLabel(trend: trend),
        ],
      ],
    );
  }
}

class _TrendLabel extends StatelessWidget {
  const _TrendLabel({required this.trend});

  final int trend;

  @override
  Widget build(BuildContext context) {
    final isUp = trend >= 0;
    final color = isUp ? Palette.green : Palette.red;

    return Row(
      mainAxisSize: .min,
      children: [
        Text(
          isUp ? '▲' : '▼',
          style: AppText.label.copyWith(fontSize: 8, color: color),
        ),
        const SizedBox(width: 3),
        Text(
          '${trend.abs()}',
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ],
    );
  }
}

/// Win-rate percentage, a W/D/L proportion bar, the games count, and (unless
/// compact) the last-5-results streak chips.
class FormCell extends StatelessWidget {
  const FormCell({super.key, required this.player, this.isCompact = false});

  final Player player;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;
    final total = player.wins + player.draws + player.losses;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Text('${player.winPct}%', style: AppText.bodyStrong),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '· ${board.games(count: _games.format(player.games))}',
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: 6),
          _FormBar(
            wins: player.wins,
            draws: player.draws,
            losses: player.losses,
          ),
        ],
        if (!isCompact && player.streak.isNotEmpty) ...[
          const SizedBox(height: 7),
          Center(child: StreakChips(streak: player.streak)),
        ],
      ],
    );
  }
}

/// The last-5 results as small W/D/L chips (oldest → newest, newest rightmost).
class StreakChips extends StatelessWidget {
  const StreakChips({super.key, required this.streak});

  final List<String> streak;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 3,
      children: [for (final result in streak) _StreakChip(result: result)],
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.result});

  final String result;

  @override
  Widget build(BuildContext context) {
    final color = switch (result) {
      'W' => Palette.green,
      'L' => Palette.red,
      _ => Palette.blue,
    };

    return Container(
      width: 16,
      height: 16,
      alignment: .center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        result.toUpperCase(),
        style: AppText.label.copyWith(fontSize: 9.5, color: Palette.navy1),
      ),
    );
  }
}

/// The "Play" actions: the follow heart and the gold Challenge button (which
/// opens the challenge dialog aimed at this player). The Challenge button is
/// hidden on the viewer's own row — you can't challenge yourself.
/// [isRowHovered] reveals the heart for not-yet-followed players (design
/// `.pl-row:hover .ac-icon`); a followed player's heart is always visible.
class PlayerActions extends ConsumerWidget {
  const PlayerActions({
    super.key,
    required this.player,
    this.isRowHovered = true,
  });

  final Player player;
  final bool isRowHovered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelf = ref.watch(currentUserProvider).value?.id == player.id;

    return Row(
      mainAxisSize: .min,
      mainAxisAlignment: .end,
      children: [
        FollowHeartButton(
          userId: player.id,
          isInitiallyFollowing: player.isFollowing,
          isRowHovered: isRowHovered,
        ),
        // Challenge is gated by the player's challenge-privacy setting.
        if (!isSelf && player.canChallenge) ...[
          const SizedBox(width: 6),
          GoldButton(
            onPressed: () =>
                showChallengeDialog(context, nickname: player.nickname),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Text(context.t.players.board.challenge),
          ),
        ],
      ],
    );
  }
}

class _FormBar extends StatelessWidget {
  const _FormBar({
    required this.wins,
    required this.draws,
    required this.losses,
  });

  final int wins;
  final int draws;
  final int losses;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      // width: infinity fills the available (bounded) width, so the flex
      // segments have a definite width to divide — otherwise the loose
      // constraint from the .start Column collapses them to zero.
      child: SizedBox(
        width: double.infinity,
        height: 6,
        // stretch so the segments fill the 6px height — a Row defaults to
        // crossAxisAlignment.center, which leaves the height-less ColoredBoxes
        // at zero height (invisible).
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            if (wins > 0)
              Expanded(
                flex: wins,
                child: const ColoredBox(color: Palette.green),
              ),
            if (draws > 0)
              Expanded(
                flex: draws,
                child: const ColoredBox(color: Palette.blue),
              ),
            if (losses > 0)
              Expanded(
                flex: losses,
                child: const ColoredBox(color: Palette.red),
              ),
          ],
        ),
      ),
    );
  }
}
