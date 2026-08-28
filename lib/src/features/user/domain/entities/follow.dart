/// Follower / following counts for a profile.
class FollowCounts {
  const FollowCounts({required this.followers, required this.following});

  final int followers;
  final int following;
}

/// One person the viewer follows — enough to draw a row and link to them.
class FollowedUser {
  const FollowedUser({
    required this.userId,
    required this.nickname,
    this.avatarUrl,
  });

  final int userId;
  final String nickname;
  final String? avatarUrl;
}
