import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/arena_feed_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_feed.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/featured_board.dart';
import 'package:playchess2earn/src/features/tournaments/domain/prize_race.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/arena_reactions.dart';

/// Below this the board and the feed stack instead of standing side by side.
const double _sideBySideWidth = 620;

/// The most the board is allowed to grow to.
const double _boardMax = 380;

/// A clock under this is drawn as running out.
const _dangerTime = Duration(seconds: 20);

/// The arena as something to watch: one board, chosen for the viewer and
/// played move by move, beside a feed of what the standings just did.
///
/// A spectator used to get a table and, further down, a grid of small boards
/// refreshed every fifteen seconds — nothing said which one mattered or that
/// anything had happened. The grid stays where it was for somebody who wants
/// a particular board; this is for somebody who wants the event.
class FeaturedBoardBlock extends ConsumerWidget {
  const FeaturedBoardBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paid = _tournament.prize.places.length;
    final places = paid > 0 ? paid : podiumPlaces;

    // Watched before the early return, so the feed starts collecting from the
    // first frame rather than from the first board.
    final events = ref.watch(
      arenaFeedControllerProvider(_tournament.id, places),
    );

    final featured = featuredBoardOf(
      ref.watch(tournamentBoardsProvider(_tournament.id)).value ?? const [],
      places: places,
    );

    if (featured == null) return const SizedBox.shrink();

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stage = _Stage(
            // Keyed by game: a new choice is a new board, clocks and all, not
            // the old one's state carried over to different players.
            key: ValueKey(featured.board.gameId),
            tournamentId: _tournament.id,
            featured: featured,
            isPaid: paid > 0,
          );

          final feed = _Feed(events: events);

          return constraints.maxWidth < _sideBySideWidth
              ? Column(
                  crossAxisAlignment: .stretch,
                  children: [stage, const SizedBox(height: 18), feed],
                )
              : Row(
                  crossAxisAlignment: .start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _boardMax),
                      child: stage,
                    ),
                    const SizedBox(width: 22),
                    Expanded(child: feed),
                  ],
                );
        },
      ),
    );
  }
}

/// The chosen board, kept current by the game's own topic.
class _Stage extends HookConsumerWidget {
  const _Stage({
    super.key,
    required this.tournamentId,
    required this.featured,
    required this.isPaid,
  });

  final String tournamentId;
  final FeaturedBoard featured;
  final bool isPaid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.stage;
    final board = featured.board;
    final now = useNow();
    final live = ref.watch(liveGameStateProvider(board.gameId)).value;
    final fen = live?.fen ?? board.fen;

    final reason = switch (featured.reason) {
      .leader => t.reasonLeader,
      .prizePlace => isPaid ? t.reasonPrizePlace : t.reasonPodium,
      .topBoard => t.reasonTopBoard,
    };

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            const _LiveDot(),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                t.title.toUpperCase(),
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(reason, style: AppText.bodyBold),
        const SizedBox(height: 2),
        // On a line of its own: beside the title it ran out of room at the
        // width the board is held to.
        Text(
          [
            t.board(number: board.boardNumber),
            if (board.watchers > 0)
              t.watching(count: formatCompactCount(board.watchers)),
          ].join(' · '),
          style: AppText.captionFaint,
        ),
        const SizedBox(height: 10),
        _Seat(
          player: board.black,
          remaining: _remaining(.black, live, now),
          isToMove: (live?.currentSide ?? board.turn) == .black,
        ),
        const SizedBox(height: 6),
        // A pairing the game has not opened yet has no position; a start
        // position there would be a position nobody is playing.
        if (fen == null)
          AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.navy3,
                borderRadius: AppRadii.brSm,
              ),
            ),
          )
        else
          BoardWithHands(
            fen: fen,
            board: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RawBoard(
                        // Seen from white, as the names around it are.
                        gameState:
                            (live ??
                                    positionStateFromFen(fen, id: board.gameId))
                                .copyWith(ownSide: null),
                        isPreview: true,
                      ),
                    ),
                  ),
                  // What the room is feeling, over the board it is about.
                  Positioned.fill(
                    child: ArenaReactionRain(tournamentId: tournamentId),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        _Seat(
          player: board.white,
          remaining: _remaining(.white, live, now),
          isToMove: (live?.currentSide ?? board.turn) == .white,
        ),
        const SizedBox(height: 12),
        ArenaReactionBar(
          tournamentId: tournamentId,
          onSignIn: () => const SignInRoute().go(context),
        ),
        const SizedBox(height: 12),
        GhostButton(
          onPressed: () => GameRoute(board.gameId).go(context),
          child: Text(t.open),
        ),
      ],
    );
  }

  /// A side's clock right now: the live frame's, counted down from when it
  /// arrived for the side to move, or the boards poll's until a frame lands.
  Duration _remaining(GameSide side, GameState? live, DateTime now) {
    if (live == null) return featured.board.remainingFor(side, now);

    final stored = side == .white ? live.whitePlayerTime : live.blackPlayerTime;

    if (live.currentSide != side) return stored;

    final left = stored - now.difference(live.receivedAt);

    return left.isNegative ? Duration.zero : left;
  }
}

/// One player at the featured board.
class _Seat extends StatelessWidget {
  const _Seat({
    required this.player,
    required this.remaining,
    required this.isToMove,
  });

  final TournamentBoardPlayer player;
  final Duration remaining;
  final bool isToMove;

  @override
  Widget build(BuildContext context) {
    final rank = player.rank;

    final clock = switch (isToMove) {
      true when remaining <= _dangerTime => Palette.red,
      true => Palette.yellow,
      false => Palette.inkFaint,
    };

    return Row(
      children: [
        UserAvatar(
          avatarUrl: player.avatarUrl,
          nickname: player.nickname,
          size: 26,
        ),
        const SizedBox(width: 8),
        // The name and its figures take what the clock leaves, so the clock
        // keeps the board's right edge whatever the name's length.
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  player.nickname,
                  style: AppText.bodyBold,
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ),
              if (rank != null) ...[
                const SizedBox(width: 8),
                Text('#$rank', style: AppText.captionFaint),
              ],
              const SizedBox(width: 8),
              Text(
                context.t.tournaments.race.points(points: player.points),
                style: AppText.caption,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatCountdown(remaining),
          style: AppText.h3.copyWith(color: clock),
        ),
      ],
    );
  }
}

/// The dot that says this is happening now.
class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.red,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// What the standings just did, newest first.
class _Feed extends StatelessWidget {
  const _Feed({required this.events});

  final List<ArenaEvent> events;

  /// How many lines are on screen; the controller keeps a few more so a burst
  /// does not push the last one out before it was read.
  static const int _visible = 7;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.stage;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(
          t.feed.toUpperCase(),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
        const SizedBox(height: 10),
        if (events.isEmpty)
          Text(t.feedEmpty, style: AppText.captionFaint)
        else
          ...events
              .take(_visible)
              .indexed
              .map(
                (entry) => _FeedLine(
                  // Keyed by what it says and when, so a new line is a new
                  // element and fades in instead of rewriting the one above.
                  key: ValueKey(
                    '${entry.$2.kind}-${entry.$2.nickname}-${entry.$2.minutes}-'
                    '${entry.$2.at.millisecondsSinceEpoch}',
                  ),
                  event: entry.$2,
                  isNewest: entry.$1 == 0,
                ),
              ),
      ],
    );
  }
}

class _FeedLine extends StatelessWidget {
  const _FeedLine({super.key, required this.event, required this.isNewest});

  final ArenaEvent event;
  final bool isNewest;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.stage;
    final name = event.nickname ?? '';

    final (icon, tone, text) = switch (event.kind) {
      .newLeader => (
        Icons.emoji_events_rounded,
        Palette.yellow,
        t.newLeader(name: name),
      ),
      .intoPlaces => (
        Icons.trending_up_rounded,
        Palette.green,
        t.intoPlaces(name: name, place: formatPlace(context, event.rank ?? 0)),
      ),
      .streak => (
        Icons.local_fire_department_rounded,
        Palette.red,
        t.streak(name: name),
      ),
      .minutesLeft => (
        Icons.timer_rounded,
        Palette.inkDim,
        t.minutesLeft(n: event.minutes ?? 0),
      ),
    };

    // Arrives rather than appears: a line that is simply there next frame is
    // a line nobody saw arrive.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * -6),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            Icon(icon, size: 15, color: tone),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: isNewest ? AppText.captionStrong : AppText.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
