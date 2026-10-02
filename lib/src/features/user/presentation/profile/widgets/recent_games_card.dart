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
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';

/// The "Recent games" overview card: the five most recent finished rounds — a
/// game, or one round of a series (EG-490) — rendered as compact two-player
/// rows. Tapping a row opens the game, on that round.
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
            games: games.take(5).map(recentGameFromProfile).toList(),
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
  const _Card({required this.user, required this.games, required this.onSeeAll})
    : placeholderChild = null;

  const _Card.placeholder(this.onSeeAll, this.placeholderChild)
    : user = null,
      games = const [];

  final ProfileUser? user;
  final List<RecentGame> games;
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
          : games.isEmpty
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
              children: games.indexed
                  .map(
                    (e) => _GameRow(
                      game: e.$2,
                      me: user!.name,
                      myRating: user!.rating,
                      isStriped: e.$1.isOdd,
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
    required this.me,
    required this.myRating,
    required this.isStriped,
  });

  final RecentGame game;
  final String me;
  final int? myRating;
  final bool isStriped;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => GameRoute(game.id, round: game.round).go(context),
      child: Container(
        color: isStriped ? const Color(0x59171F5B) : null,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        child: Row(
          children: [
            Icon(gameModeIcon(game.mode), size: 22, color: Palette.ink),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: GamePlayers(game: game, me: me, myRating: myRating),
            ),
            const SizedBox(width: 12),
            Expanded(flex: 3, child: GameResultText(game: game)),
            const SizedBox(width: 12),
            SizedBox(width: 64, child: GameMoney(amount: game.money)),
          ],
        ),
      ),
    );
  }
}
