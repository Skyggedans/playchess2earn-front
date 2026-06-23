import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/recent_games_card.dart';

/// The Overview tab: a main column (rating + recent games) beside a rail of
/// secondary cards, collapsing to a single column on narrow windows.
class OverviewTab extends StatelessWidget {
  const OverviewTab({
    super.key,
    required this.user,
    required this.userId,
    required this.isOwn,
    required this.onGoToGames,
    required this.onGoToFriends,
  });

  final ProfileUser user;
  final int? userId;
  final bool isOwn;
  final VoidCallback onGoToGames;
  final VoidCallback onGoToFriends;

  @override
  Widget build(BuildContext context) {
    final main = [
      RatingCard(user: user),
      RecentGamesCard(user: user, userId: userId, onSeeAll: onGoToGames),
    ];

    final rail = [
      if (isOwn) ...[const ChallengesCard(), const ReferralCard()],
      AboutCard(user: user, isOwn: isOwn),
      FriendsPreviewCard(
        count: user.friendsCount,
        isOwn: isOwn,
        onSeeAll: onGoToFriends,
      ),
      const ActivityCard(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.maxWidth <= 980;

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
    final out = <Widget>[];

    for (var i = 0; i < children.length; i++) {
      if (i > 0) out.add(const SizedBox(height: 18));

      out.add(children[i]);
    }

    return out;
  }
}
