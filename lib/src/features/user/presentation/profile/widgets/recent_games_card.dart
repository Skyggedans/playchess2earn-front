import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game_mapper.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_entry_group.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_preview.dart';

/// The "Recent games" overview card: the five most recent games, a match of
/// several rounds counting as one (EG-814) and opening to its rounds. Each row
/// is the profile owner's result, the opponent, the mode and what the game
/// moved; tapping one opens the game, on that round, and hovering it (or a
/// long press on touch) previews the final position.
class RecentGamesCard extends ConsumerWidget {
  const RecentGamesCard({
    super.key,
    required this.user,
    required this.userId,
    required this.onSeeAll,
  });

  final ProfileUser user;
  final int userId;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(profileGamesProvider(userId))
        .when(
          data: (games) => _Card(
            user: user,
            entries: groupMatches(
              games.map(recentGameFromProfile).toList(),
            ).take(5).toList(),
            onSeeAll: onSeeAll,
          ),
          loading: () => _Card.placeholder(onSeeAll, const _Loading()),
          // An empty history and a history that would not load used to look
          // identical here — same words' worth of grey text — so a broken
          // request confidently told people they had never played. They are
          // different states and now say so, and only one of them is worth
          // offering a retry for.
          error: (_, _) => _Card.placeholder(
            onSeeAll,
            EmptyState(
              title: context.t.user.profile.recentGames.cantLoad,
              subtitle: context.t.user.profile.recentGames.cantLoadSub,
              icon: Icons.cloud_off_rounded,
              action: GhostButton(
                onPressed: () => ref.invalidate(profileGamesProvider(userId)),
                child: Text(context.t.user.profile.recentGames.retry),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            ),
          ),
        );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.user,
    required this.entries,
    required this.onSeeAll,
  }) : placeholderChild = null;

  const _Card.placeholder(this.onSeeAll, this.placeholderChild)
    : user = null,
      entries = const [];

  final ProfileUser? user;
  final List<GameEntry> entries;
  final VoidCallback onSeeAll;
  final Widget? placeholderChild;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      isPadded: false,
      title: context.t.user.profile.recentGames.title,
      action: PfCardLink(
        label: context.t.user.profile.actions.allGames,
        onTap: onSeeAll,
      ),
      child: placeholderChild != null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(child: placeholderChild),
            )
          : entries.isEmpty
          ? EmptyState(
              title: context.t.user.profile.recentGames.empty,
              subtitle: context.t.user.profile.recentGames.emptySub,
              icon: Icons.history_rounded,
              action: GhostButton(
                onPressed: () => context.go('/'),
                child: Text(context.t.user.profile.recentGames.emptyCta),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            )
          : Column(
              crossAxisAlignment: .stretch,
              children: entries.indexed
                  .map(
                    (e) => GameEntryGroup(
                      key: ValueKey(e.$2.row.id),
                      entry: e.$2,
                      row:
                          (
                            game, {
                            required isExpanded,
                            required onToggle,
                            required isRound,
                          }) => _GameRow(
                            game: game,
                            isStriped: e.$1.isOdd,
                            isExpanded: isExpanded,
                            onToggle: onToggle,
                            isRound: isRound,
                          ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(strokeWidth: 2.2, color: Palette.yellow),
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.game,
    required this.isStriped,
    required this.isExpanded,
    required this.onToggle,
    required this.isRound,
  });

  /// The narrowest card that still has a Result and a Date column.
  static const _wideMinWidth = 520.0;

  final RecentGame game;
  final bool isStriped;
  final bool isExpanded;
  final VoidCallback? onToggle;
  final bool isRound;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideMinWidth;

        return GamePreview(
          game: game,
          child: InkWell(
            onTap:
                onToggle ??
                () => GameRoute(game.id, round: game.round).go(context),
            child: Container(
              color: isStriped ? const Color(0x59171F5B) : null,
              padding: EdgeInsetsDirectional.fromSTEB(
                isRound ? 42 : 18,
                11,
                18,
                11,
              ),
              child: Row(
                children: [
                  GameResultBadge(result: game.result),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 5,
                    child: GamePlayers(
                      game: game,
                      hasResultColumn: isWide,
                      hasDateColumn: isWide,
                      isExpanded: isExpanded,
                      onToggle: onToggle,
                    ),
                  ),
                  if (isWide) ...[
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: GameResultText(game: game)),
                  ],
                  const SizedBox(width: 12),
                  SizedBox(width: 84, child: GameMoney(game: game)),
                  if (isWide) ...[
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 72,
                      child: GameDate(at: game.playedAt, align: .end),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
