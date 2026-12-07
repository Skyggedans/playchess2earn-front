import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_activity_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/presence_format.dart';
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
/// `/@<nickname>` renders another player's, fetched by nickname.
///
/// Both branches wait for a real [User] before they draw anything. They used to
/// overlay what they had onto a fixture persona, which meant a cold start on
/// `/@me` rendered somebody who does not exist — name, country, join date,
/// 4,101 games and all.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({
    super.key,
    required this.nickname,
    this.tab = 'overview',
    this.initialCaseId,
  });

  /// The visited user's nickname, or null for `/@me` (own profile).
  final String? nickname;

  /// The selected tab key from the URL (`/@<nickname>/<tab>`); 'overview' when
  /// the path has no tab segment.
  final String tab;

  /// `?case=<id>` — the archived Tribunal case a link points at. The panel
  /// otherwise opens the newest, so a link to a particular verdict could not
  /// reach it.
  final int? initialCaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = nickname;

    if (name == null) {
      // `/@me` IS the signed-in user, so there is nothing honest to draw until
      // the session resolves. Waiting here costs no SEO: `/@me` is Disallow'd
      // in robots.txt and never crawled, unlike the routes the `isLoading`
      // short-circuit in `resolveRedirect` exists to keep unblocked.
      return ref
          .watch(currentUserProvider)
          .when(
            // A null user is a guest already being redirected to sign-in, not a
            // destination — the same spinner, because the next frame is
            // somewhere else.
            data: (user) => user == null
                ? const _ProfileStatus(child: _Spinner())
                : _ProfileScaffold(
                    profileUser: user,
                    isOwn: true,
                    nickname: null,
                    tab: tab,
                    initialCaseId: initialCaseId,
                  ),
            loading: () => const _ProfileStatus(child: _Spinner()),
            error: (_, _) => _ProfileStatus(child: _CantLoad()),
          );
    }

    final current = ref.watch(currentUserProvider).value;

    return ref
        .watch(profileUserProvider(name))
        .when(
          data: (u) {
            final isOwn = current != null && current.nickname == name;

            return _ProfileScaffold(
              // On your own @nickname prefer the session's copy: it is the one
              // that refreshes after a settings save.
              profileUser: isOwn ? current : u,
              isOwn: isOwn,
              nickname: name,
              tab: tab,
              initialCaseId: initialCaseId,
            );
          },
          loading: () => const _ProfileStatus(child: _Spinner()),
          // An unknown @nickname is a dead link, not a broken profile.
          error: (error, _) => isNotFoundError(error)
              ? const NotFoundPage()
              : _ProfileStatus(child: _CantLoad()),
        );
  }
}

/// Formats an epoch-millis timestamp as `Mon d, yyyy`, or '' when absent.
String _memberSince(int? epochMs) {
  if (epochMs == null) return '';

  final d = DateTime.fromMillisecondsSinceEpoch(epochMs);

  return appDate('MMM d, yyyy').format(d);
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

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 28,
      height: 28,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.yellow),
    );
  }
}

class _CantLoad extends StatelessWidget {
  const _CantLoad();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.t.user.profile.status.cantLoadProfile,
      style: AppText.bodyBold.copyWith(color: Palette.inkDim),
    );
  }
}

/// The profile chrome: header, tab bar and per-tab body.
class _ProfileScaffold extends ConsumerWidget {
  const _ProfileScaffold({
    required this.profileUser,
    required this.isOwn,
    required this.nickname,
    required this.tab,
    required this.initialCaseId,
  });

  /// The real user this page is about. Never null: both branches of
  /// [ProfilePage] wait for one, so there is no frame in which the page renders
  /// without it.
  final User profileUser;
  final bool isOwn;
  final String? nickname;
  final String tab;

  /// `?case=<id>` — the archived Tribunal case a link points at.
  final int? initialCaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = profileUser.id;

    final friendsCount = ref.watch(friendsProvider(id)).value?.length;
    final followers = ref.watch(followCountsProvider(id)).value?.followers;

    // Lifetime winnings, rounded to whole dollars: the header renders it with
    // thousands separators and no cents, and a figure this size is a headline
    // rather than an accounting line. Null while in flight and null on failure
    // — both mean "this page does not know", and both draw a dash.
    final earned = ref.watch(userEarningsProvider(id)).value?.totalUsd.round();

    // Open-case count is platform-wide (not per-profile).
    final openCasesCount = ref.watch(openCaseCountProvider).value;

    final user = ProfileUser(
      name: profileUser.nickname,
      // The server derives the badge from the headline rating.
      title: profileUser.title ?? '',
      country: profileUser.country ?? '',
      member: _memberSince(profileUser.createdAt),
      // One code path for everybody now. The server answers this for your own
      // profile too — it states `online` rather than looking it up, because
      // whoever is reading that response is demonstrably here — so there is no
      // `isOwn` branch left to get wrong. An empty string means the account's
      // privacy setting does not admit this viewer, and draws nothing.
      active: presenceLabel(context, profileUser.presence),
      isOnline: profileUser.presence?.isOnline ?? false,
      rating: profileUser.rating,
      reputation: profileUser.reputation,
      reputationBand: profileUser.reputationBand,
      // From the PUBLIC /user/{nickname}, not the length of the authenticated
      // history list: the backend counts both from GameStatus.FINISHED, so it
      // is the same number — and this one is a real number for a signed-out
      // visitor, who cannot read /game/history/{id} at all.
      games: profileUser.gamesCompleted,
      timePlayed: profileUser.timePlayedMs == null
          ? null
          : formatPlayedTime(profileUser.timePlayedMs!),
      completed: completedPct(
        profileUser.gamesCompleted,
        profileUser.gamesStarted,
      ),
      earned: earned,
      followers: followers,
    );

    final tabs = _buildTabs(context, user, isOwn, friendsCount, openCasesCount);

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
        child: PageContent(
          top: 0,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              ProfileHeader(
                user: user,
                userId: id,
                avatarUrl: profileUser.avatarUrl,
                isOwn: isOwn,
                onReputationTap: () => goToTab('reputation'),
                challengePolicy: profileUser.challengePolicy,
                winnerBadges: profileUser.winnerBadges,
                backerBadgeLabel: profileUser.backerBadgeLabel,
                backerBadgeIcon: profileUser.backerBadgeIcon,
                isBot: profileUser.isBot,
              ),
              // "I backed on Kickstarter" (EG-877): only on the player's own
              // profile, and drawn as nothing until the server answers.
              if (isOwn)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: KickstarterBackerCard(),
                ),
              ProfileTabs(tabs: tabs, selected: selected, onSelect: goToTab),
              _TabBody(
                tab: selected,
                user: user,
                aboutUser: profileUser,
                userId: id,
                isOwn: isOwn,
                onSelectTab: goToTab,
                initialCaseId: initialCaseId,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<ProfileTab> _buildTabs(
    BuildContext context,
    ProfileUser user,
    bool isOwn,
    int? friendsCount,
    int? openCasesCount,
  ) {
    final tabs = context.t.user.profile.tabs;

    // A count the page does not have yet stays blank rather than showing a
    // number: a pill is small enough that a wrong figure in it reads as fact.
    return [
      (key: 'overview', label: tabs.overview, count: null),
      (
        key: 'games',
        label: tabs.games,
        count: user.games == null ? null : _thousands(user.games!),
      ),
      (key: 'trophies', label: tabs.trophies, count: null),
      (key: 'friends', label: tabs.friends, count: friendsCount?.toString()),
      (
        key: 'reputation',
        label: tabs.reputation,
        count: user.reputation?.toString(),
      ),
      if (isOwn) ...[
        // One tab for the money (EG-813): the balance, its ledger, the
        // credits and the on-chain history. `/@me/balance` forwards here.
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
    required this.initialCaseId,
  });

  final String tab;
  final ProfileUser user;
  final User aboutUser;
  final int userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  /// `?case=<id>` — the archived Tribunal case to open, when a link named one.
  final int? initialCaseId;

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
        onGoToTrophies: () => onSelectTab('trophies'),
      );
    }

    if (tab == 'games') {
      return GamesTab(user: user, userId: userId, isOwn: isOwn);
    }

    if (tab == 'trophies') {
      return TrophiesTab(userId: userId, isOwn: isOwn);
    }

    if (tab == 'friends') {
      return FriendsTab(user: user, userId: userId, isOwn: isOwn);
    }

    if (tab == 'reputation') {
      return ReputationTab(
        userId: userId,
        isOwn: isOwn,
        onSelectTab: onSelectTab,
        nickname: user.name,
      );
    }

    // Own-profile only, stated here as well as in the tab list. The list is
    // what keeps the tab off a stranger's profile today, via the clamp that
    // rewrites an unknown segment to Overview — a guard by side effect, in a
    // place nobody reading this method would look.
    if (tab == 'referrals' && isOwn) {
      return ReferralsTab(userId: userId);
    }

    if (tab == 'tribunal') {
      return TribunalTab(initialCaseId: initialCaseId);
    }

    if (tab == 'wallet' && isOwn) {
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
