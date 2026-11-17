import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_view_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/recent_games_card.dart';

/// The Overview tab: a main column (rating + recent games) beside a rail of
/// secondary cards, collapsing to a single column on narrow windows.
class OverviewTab extends StatelessWidget {
  const OverviewTab({
    super.key,
    required this.user,
    required this.aboutUser,
    required this.userId,
    required this.isOwn,
    required this.onGoToGames,
    required this.onGoToFriends,
    required this.onGoToReferrals,
    required this.onGoToTrophies,
  });

  final ProfileUser user;
  final User aboutUser;
  final int userId;
  final bool isOwn;
  final VoidCallback onGoToGames;
  final VoidCallback onGoToFriends;
  final VoidCallback onGoToReferrals;
  final VoidCallback onGoToTrophies;

  @override
  Widget build(BuildContext context) {
    final main = [
      RatingCard(rating: user.rating, userId: userId),
      RecentGamesCard(user: user, userId: userId, onSeeAll: onGoToGames),
    ];

    final rail = [
      if (isOwn) ...[
        const ChallengesCard(),
        ReferralCard(onOpen: onGoToReferrals),
      ],
      AboutCard(user: user, aboutUser: aboutUser, isOwn: isOwn),
      // The mockup's order: the brand and the trophy case sit between About
      // and the friends preview (design/profile-overview.jsx:252-260).
      SponsorCard(isOwn: isOwn, sponsor: aboutUser.sponsor),
      TrophiesShowcaseCard(userId: userId, onSeeAll: onGoToTrophies),
      FriendsPreviewCard(userId: userId, isOwn: isOwn, onSeeAll: onGoToFriends),
      ActivityCard(userId: userId),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        if (isStacked) {
          return Column(
            crossAxisAlignment: .stretch,
            children: _withGaps([...main, ...rail]),
          );
        }

        return Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .stretch,
                children: _withGaps(main),
              ),
            ),
            const SizedBox(width: 22),
            SizedBox(
              width: 320,
              child: Column(
                crossAxisAlignment: .stretch,
                children: _withGaps(rail),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _withGaps(List<Widget> children) {
    return children.indexed.expand((entry) {
      final (i, child) = entry;

      return [if (i > 0) const SizedBox(height: 18), child];
    }).toList();
  }
}
