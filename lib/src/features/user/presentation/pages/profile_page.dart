import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_user_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/friends_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_tabs.dart';

/// The user Profile page. `/@me` renders the signed-in user's own profile;
/// `/@<userId>` renders another player's, fetched by id. Demo data still fills
/// the fields the backend doesn't expose yet (see [profile_demo_data.dart]).
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.nickname});

  /// The visited user's nickname, or null for `/@me` (own profile).
  final String? nickname;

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
            );

      return _ProfileScaffold(
        user: user,
        isOwn: true,
        profileUserId: current?.id,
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
            );

            return _ProfileScaffold(
              user: user,
              isOwn: false,
              profileUserId: u.id,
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
          error: (_, _) => _ProfileStatus(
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
class _ProfileScaffold extends HookConsumerWidget {
  const _ProfileScaffold({
    required this.user,
    required this.isOwn,
    required this.profileUserId,
  });

  final ProfileUser user;
  final bool isOwn;
  final int? profileUserId;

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

    final shownUser = user.copyWith(
      games: realGamesCount,
      friendsCount: realFriendsCount,
    );

    final tab = useState('overview');
    final tabs = _buildTabs(context, shownUser, isOwn);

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
                    onReputationTap: () => tab.value = 'reputation',
                  ),
                  ProfileTabs(
                    tabs: tabs,
                    selected: tab.value,
                    onSelect: (key) => tab.value = key,
                  ),
                  _TabBody(
                    tab: tab.value,
                    user: shownUser,
                    userId: profileUserId,
                    isOwn: isOwn,
                    onSelectTab: (key) => tab.value = key,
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
  ) {
    final tabs = context.t.user.profile.tabs;

    return [
      (key: 'overview', label: tabs.overview, count: null),
      (key: 'games', label: tabs.games, count: _thousands(user.games)),
      (key: 'trophies', label: tabs.trophies, count: null),
      (key: 'friends', label: tabs.friends, count: '${user.friendsCount}'),
      (key: 'reputation', label: tabs.reputation, count: '${user.reputation}'),
      if (isOwn) ...[
        (key: 'balance', label: tabs.balance, count: null),
        (key: 'wallet', label: tabs.wallet, count: null),
      ],
      (key: 'tribunal', label: tabs.tribunal, count: '3'),
    ];
  }

  static String _thousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();

    digits.split('').indexed.forEach((e) {
      final (i, d) = e;

      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');

      buffer.write(d);
    });

    return buffer.toString();
  }
}

class _TabBody extends StatelessWidget {
  const _TabBody({
    required this.tab,
    required this.user,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
  });

  final String tab;
  final ProfileUser user;
  final int? userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context) {
    if (tab == 'overview') {
      return OverviewTab(
        user: user,
        userId: userId,
        isOwn: isOwn,
        onGoToGames: () => onSelectTab('games'),
        onGoToFriends: () => onSelectTab('friends'),
      );
    }

    if (tab == 'games') {
      return GamesTab(user: user, userId: userId);
    }

    if (tab == 'friends') {
      return FriendsTab(user: user, userId: userId, isOwn: isOwn);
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
