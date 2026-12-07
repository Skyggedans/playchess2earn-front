import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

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

    // Three values, not two: the design gives idle an olive dot but faint text,
    // so the dot colour and the label colour are not the same thing.
    final (statusLabel, statusColor, labelColor) = switch (player.presence) {
      .playing => (board.statusPlaying, Palette.yellow, Palette.yellow),
      .online => (board.statusOnline, Palette.green, Palette.green),
      .idle => (board.statusIdle, Palette.idle, Palette.inkFaint),
      .offline => (board.statusOffline, Palette.inkFaint, Palette.inkFaint),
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
                  // No rating pill here: the Rating column says the number,
                  // and the same figure twice in a row is noise (EG-791).
                  if (player.isBot) ...[
                    const SizedBox(width: 6),
                    const BotBadge(),
                  ],
                  if (player.title != null) ...[
                    const SizedBox(width: 6),
                    TitleBadge(player.title!),
                  ],
                  if (player.backerBadgeLabel case final backer?) ...[
                    const SizedBox(width: 6),
                    BackerBadge(label: backer, icon: player.backerBadgeIcon),
                  ],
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
                              color: labelColor,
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
          PositionedDirectional(
            end: -2,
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

/// Win-rate percentage and the games count, with the W/D/L record in its
/// tooltip, and (unless compact) the last-5-results streak chips under it.
///
/// No proportion bar: the percentage and the chips already say the record,
/// and a third encoding of it only made every row taller (EG-791).
class FormCell extends StatelessWidget {
  const FormCell({super.key, required this.player, this.isCompact = false});

  final Player player;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        Tooltip(
          message: board.formTooltip(
            wins: player.wins,
            draws: player.draws,
            losses: player.losses,
          ),
          child: Row(
            children: [
              Text('${player.winPct}%', style: AppText.bodyStrong),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '· ${board.games(n: player.games, count: appDecimal().format(player.games))}',
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
              ),
            ],
          ),
        ),
        if (!isCompact && player.streak.isNotEmpty) ...[
          const SizedBox(height: 6),
          StreakChips(streak: player.streak),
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

    final t = context.t.players.board;

    final label = switch (result) {
      'W' => t.streakWin,
      'L' => t.streakLoss,
      _ => t.streakDraw,
    };

    return Tooltip(
      message: label,
      child: Container(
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
      ),
    );
  }
}

/// The "Play" actions: the follow heart, a Watch link for a player who is at a
/// board right now, and the gold Challenge button (which opens the challenge
/// dialog aimed at this player). The Challenge button is hidden on the viewer's
/// own row — you can't challenge yourself.
///
/// Watch is where the design's row click went. Tapping the row here opens the
/// detail panel instead, so the "go and watch their game" the design wanted
/// gets its own affordance rather than being lost — and it only exists when
/// there is actually a board to open.
///
/// [isRowHovered] reveals the heart for not-yet-followed players (design
/// `.pl-row:hover .ac-icon`); a followed player's heart is always visible.
/// [showFollow] drops it entirely, which is what the narrowest layout does.
class PlayerActions extends ConsumerWidget {
  const PlayerActions({
    super.key,
    required this.player,
    this.isRowHovered = true,
    this.showFollow = true,
  });

  final Player player;
  final bool isRowHovered;
  final bool showFollow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelf = ref.watch(currentUserProvider).value?.id == player.id;

    // A challenge to this player still waiting for their answer (EG-800): a
    // second one would only be refused, so the button says it went instead.
    final pending = isSelf
        ? null
        : ref.watch(outgoingChallengeToProvider(player.nickname));

    final watchableGameId = player.presence == .playing
        ? player.currentGameId
        : null;

    return Row(
      mainAxisSize: .min,
      mainAxisAlignment: .end,
      children: [
        if (showFollow)
          FollowHeartButton(
            userId: player.id,
            isInitiallyFollowing: player.isFollowing,
            isRowHovered: isRowHovered,
          ),
        if (watchableGameId != null) ...[
          const SizedBox(width: 6),
          // An icon, not a label: the design's Play column is already exactly
          // full with the heart and the Challenge button, and a third worded
          // button would push one of them out of the row.
          Tooltip(
            message: context.t.players.board.watch,
            child: IconButton(
              onPressed: () => GameRoute(watchableGameId).go(context),
              icon: const Icon(Icons.visibility_outlined, size: 18),
              color: Palette.inkDim,
              hoverColor: Palette.yellowFill08,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              padding: EdgeInsets.zero,
              style: const ButtonStyle(tapTargetSize: .shrinkWrap),
            ),
          ),
        ],
        // The viewer's own row says so where the button would be; an empty
        // cell read as a layout fault (EG-791).
        if (isSelf) ...[
          const SizedBox(width: 6),
          Text(
            context.t.players.board.you,
            style: AppText.bodyStrong.copyWith(color: Palette.inkDim),
          ),
        ],
        if (pending != null) ...[
          const SizedBox(width: 6),
          _SentChallenge(challenge: pending),
        ]
        // Challenge is gated by the player's challenge-privacy setting.
        else if (!isSelf && player.canChallenge) ...[
          const SizedBox(width: 6),
          // Flexible so the label gives way rather than the row overflowing:
          // this column is the tightest on the board and the one that gained an
          // action the design did not have.
          Flexible(
            child: GoldButton(
              onPressed: () =>
                  showChallengeDialog(context, nickname: player.nickname),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(
                context.t.players.board.challenge,
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "Sent" where Challenge was, with the way to take the challenge back: the
/// viewer has already challenged this player and is waiting for an answer.
class _SentChallenge extends ConsumerWidget {
  const _SentChallenge({required this._challenge});

  final Game _challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.t.players.board;

    Future<void> cancel() async {
      final snack = AppSnack.of(context);

      try {
        await ref
            .read(outgoingChallengesControllerProvider.notifier)
            .cancel(_challenge);
      } catch (_) {
        snack.error(strings.cancelChallengeError);
      }
    }

    return Row(
      mainAxisSize: .min,
      children: [
        Text(
          strings.sent,
          style: AppText.bodyStrong.copyWith(color: Palette.inkDim),
        ),
        Tooltip(
          message: strings.cancelChallenge,
          child: IconButton(
            onPressed: cancel,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: Palette.inkDim,
            hoverColor: Palette.yellowFill08,
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            style: const ButtonStyle(tapTargetSize: .shrinkWrap),
          ),
        ),
      ],
    );
  }
}

/// The money column: "Total won" with the average stake beneath it (design
/// `.ec-val` / `.ec-sub`).
///
/// The sub-line is what compact density drops, and it disappears for a player
/// who has never staked — "avg stake ⛁0" would read as a fact rather than an
/// absence.
class EarnedCell extends StatelessWidget {
  const EarnedCell({
    super.key,
    required this.earned,
    this.avgStake,
    this.isCompact = false,
  });

  final double earned;
  final double? avgStake;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final stake = avgStake;

    // Both lines shrink rather than overflow. The column is a fixed 114px and
    // the figure is unbounded — a player up six digits, or a locale whose
    // grouping is wider — and a money column that spills yellow-and-black
    // stripes over the Play button is worse than one rendered a point smaller.
    return Column(
      crossAxisAlignment: .end,
      mainAxisSize: .min,
      children: [
        FittedBox(
          fit: .scaleDown,
          alignment: .centerEnd,
          child: CoinAmount(
            amount: formatCoinAmountGrouped(earned),
            size: 13,
            color: Palette.yellow,
            style: AppText.bodyBold.copyWith(
              fontSize: 16,
              color: Palette.yellow,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (!isCompact && stake != null) ...[
          const SizedBox(height: 3),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerEnd,
            child: Row(
              mainAxisSize: .min,
              children: [
                Text(
                  '${context.t.players.board.avgStake} ',
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
                CoinAmount(
                  amount: formatCoinAmountGrouped(stake),
                  size: 10,
                  color: Palette.inkDim,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
