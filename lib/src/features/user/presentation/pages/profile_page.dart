import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_activity_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_stats_format.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/friends_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_tabs.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/referrals_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/reputation_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/trophies_tab.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

/// The user Profile page. `/@me` renders the signed-in user's own profile;
/// `/@<userId>` renders another player's, fetched by id. Demo data still fills
/// the fields the backend doesn't expose yet (see [profile_demo_data.dart]).
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.nickname, this.tab = 'overview'});

  /// The visited user's nickname, or null for `/@me` (own profile).
  final String? nickname;

  /// The selected tab key from the URL (`/@<nickname>/<tab>`); 'overview' when
  /// the path has no tab segment.
  final String tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentUserProvider).value;

    final isOwn =
        nickname == null || (current != null && nickname == current.nickname);

    if (isOwn) {
      // Real identity overlaid on the demo template; empty strings hide a
      // segment. "Online now" is honest — the signed-in user is here.
      final user = current == null
          ? profileMe
          : profileMe.copyWith(
              name: current.nickname,
              rating: current.rating,
              country: current.country ?? '',
              member: _memberSince(current.createdAt),
              active: context.t.user.profile.status.onlineNow,
              isOnline: true,
              timePlayed: current.timePlayedMs == null
                  ? null
                  : formatPlayedTime(current.timePlayedMs!),
              completed: current.gamesStarted == null
                  ? null
                  : completedPct(current.gamesCompleted, current.gamesStarted),
            );

      return _ProfileScaffold(
        user: user,
        aboutUser: current,
        isOwn: true,
        profileUserId: current?.id,
        nickname: nickname,
        tab: tab,
      );
    }

    return ref
        .watch(profileUserProvider(nickname!))
        .when(
          data: (u) {
            final user = profileThem.copyWith(
              name: u.nickname,
              rating: u.rating ?? profileThem.rating,
              country: u.country ?? '',
              member: _memberSince(u.createdAt),
              // No last-seen signal for other players.
              active: '',
              isOnline: false,
              timePlayed: u.timePlayedMs == null
                  ? null
                  : formatPlayedTime(u.timePlayedMs!),
              completed: u.gamesStarted == null
                  ? null
                  : completedPct(u.gamesCompleted, u.gamesStarted),
            );

            return _ProfileScaffold(
              user: user,
              aboutUser: u,
              isOwn: false,
              profileUserId: u.id,
              nickname: nickname,
              tab: tab,
            );
          },
          loading: () => const _ProfileStatus(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Palette.yellow,
              ),
            ),
          ),
          // An unknown @nickname is a dead link, not a broken profile.
          error: (error, _) => isNotFoundError(error)
              ? const NotFoundPage()
              : _ProfileStatus(
                  child: Text(
                    context.t.user.profile.status.cantLoadProfile,
                    style: AppText.bodyBold.copyWith(color: Palette.inkDim),
                  ),
                ),
        );
  }

  /// Formats an epoch-millis timestamp as `Mon d, yyyy`, or '' when absent.
  static String _memberSince(int? epochMs) {
    if (epochMs == null) return '';

    final d = DateTime.fromMillisecondsSinceEpoch(epochMs);

    return DateFormat('MMM d, yyyy').format(d);
  }
}

/// A centered status (loading / error) shown in place of the profile body.
class _ProfileStatus extends StatelessWidget {
  const _ProfileStatus({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.navy1,
      child: SizedBox(height: 320, child: Center(child: child)),
    );
  }
}

/// The profile chrome: header, tab bar and per-tab body. Holds the selected tab
/// and overlays the real games-played count once the history loads.
class _ProfileScaffold extends ConsumerWidget {
  const _ProfileScaffold({
    required this.user,
    required this.aboutUser,
    required this.isOwn,
    required this.profileUserId,
    required this.nickname,
    required this.tab,
  });

  final ProfileUser user;
  final User? aboutUser;
  final bool isOwn;
  final int? profileUserId;
  final String? nickname;
  final String tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Games-played and friends counts come from real lists once loaded; demo
    // values stand in until then.
    final realGamesCount = profileUserId == null
        ? null
        : ref.watch(profileGamesProvider(profileUserId!)).value?.length;

    final realFriendsCount = profileUserId == null
        ? null
        : ref.watch(friendsProvider(profileUserId!)).value?.length;

    final realFollowersCount = profileUserId == null
        ? null
        : ref.watch(followCountsProvider(profileUserId!)).value?.followers;

    // Open-case count is platform-wide (not per-profile).
    final openCasesCount = ref.watch(openCaseCountProvider).value;

    // Lifetime winnings, rounded to whole dollars: the header renders it with
    // thousands separators and no cents, and a figure this size is a headline
    // rather than an accounting line.
    final realEarned = profileUserId == null
        ? null
        : ref
              .watch(userEarningsProvider(profileUserId!))
              .value
              ?.totalUsd
              .round();

    final shownUser = user.copyWith(
      games: realGamesCount,
      friendsCount: realFriendsCount,
      followers: realFollowersCount,
      earned: realEarned,
      // The server derives the badge from the headline rating; the demo
      // template's own value is only ever a placeholder.
      title: aboutUser?.title ?? '',
      reputation: aboutUser?.reputation ?? user.reputation,
    );

    final tabs = _buildTabs(
      context,
      shownUser,
      isOwn,
      realGamesCount,
      realFriendsCount,
      openCasesCount,
    );

    // Clamp an unknown URL segment (e.g. /@me/garbage) to Overview.
    final selected = tabs.any((t) => t.key == tab) ? tab : 'overview';

    void goToTab(String key) {
      final base = nickname == null
          ? '/@me'
          : '/@${Uri.encodeComponent(nickname!)}';

      context.go(key == 'overview' ? base : '$base/$key');
    }

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                0,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  ProfileHeader(
                    user: shownUser,
                    userId: profileUserId,
                    isOwn: isOwn,
                    onReputationTap: () => goToTab('reputation'),
                    challengePolicy:
                        aboutUser?.challengePolicy ?? ChallengePolicy.everyone,
                  ),
                  ProfileTabs(
                    tabs: tabs,
                    selected: selected,
                    onSelect: goToTab,
                  ),
                  _TabBody(
                    tab: selected,
                    user: shownUser,
                    aboutUser: aboutUser,
                    userId: profileUserId,
                    isOwn: isOwn,
                    onSelectTab: goToTab,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<ProfileTab> _buildTabs(
    BuildContext context,
    ProfileUser user,
    bool isOwn,
    int? gamesCount,
    int? friendsCount,
    int? openCasesCount,
  ) {
    final tabs = context.t.user.profile.tabs;

    // Counts that come from real async lists stay blank until loaded — the demo
    // template must not flash a placeholder number on the tab.
    return [
      (key: 'overview', label: tabs.overview, count: null),
      (
        key: 'games',
        label: tabs.games,
        count: gamesCount == null ? null : _thousands(gamesCount),
      ),
      (key: 'trophies', label: tabs.trophies, count: null),
      (key: 'friends', label: tabs.friends, count: friendsCount?.toString()),
      (key: 'reputation', label: tabs.reputation, count: '${user.reputation}'),
      if (isOwn) ...[
        (key: 'balance', label: tabs.balance, count: null),
        (key: 'wallet', label: tabs.wallet, count: null),
        // Own-profile only: the invite list is private ("only you see this").
        (key: 'referrals', label: tabs.referrals, count: null),
      ],
      (
        key: 'tribunal',
        label: tabs.tribunal,
        count: openCasesCount?.toString(),
      ),
    ];
  }

  static String _thousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();

    for (final (i, d) in digits.split('').indexed) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');

      buffer.write(d);
    }

    return buffer.toString();
  }
}

class _TabBody extends StatelessWidget {
  const _TabBody({
    required this.tab,
    required this.user,
    required this.aboutUser,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
  });

  final String tab;
  final ProfileUser user;
  final User? aboutUser;
  final int? userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context) {
    if (tab == 'overview') {
      return OverviewTab(
        user: user,
        aboutUser: aboutUser,
        userId: userId,
        isOwn: isOwn,
        onGoToGames: () => onSelectTab('games'),
        onGoToFriends: () => onSelectTab('friends'),
        onGoToReferrals: () => onSelectTab('referrals'),
      );
    }

    if (tab == 'games') {
      return GamesTab(user: user, userId: userId);
    }

    if (tab == 'trophies') {
      return TrophiesTab(userId: userId, isOwn: isOwn);
    }

    if (tab == 'friends') {
      return FriendsTab(user: user, userId: userId, isOwn: isOwn);
    }

    if (tab == 'reputation') {
      return ReputationTab(
        user: user,
        userId: userId,
        isOwn: isOwn,
        onSelectTab: onSelectTab,
      );
    }

    if (tab == 'referrals') {
      return ReferralsTab(userId: userId);
    }

    if (tab == 'tribunal') {
      return const TribunalTab();
    }

    if (tab == 'balance') {
      return BalanceTab(userId: userId);
    }

    if (tab == 'wallet') {
      return WalletTab(userId: userId);
    }

    return _ComingSoon(tab: tab);
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.tab});

  final String tab;

  @override
  Widget build(BuildContext context) {
    final tabs = context.t.user.profile.tabs;

    final label = switch (tab) {
      'overview' => tabs.overview,
      'games' => tabs.games,
      'trophies' => tabs.trophies,
      'friends' => tabs.friends,
      'reputation' => tabs.reputation,
      'balance' => tabs.balance,
      'wallet' => tabs.wallet,
      'referrals' => tabs.referrals,
      'tribunal' => tabs.tribunal,
      _ => tab[0].toUpperCase() + tab.substring(1),
    };

    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.construction_rounded,
            size: 32,
            color: Palette.inkFaint,
          ),
          const SizedBox(height: 12),
          Text(
            context.t.user.profile.status.comingSoon(label: label),
            style: AppText.actionStrong.copyWith(color: Palette.inkDim),
          ),
        ],
      ),
    );
  }
}
