import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

/// A friend's coarse presence. ONLINE is not produced by the backend yet
/// (no global presence registry); today only PLAYING and OFFLINE appear.
enum FriendPresence { online, playing, offline }

/// The signed-in viewer's relationship to a profile user, driving the profile
/// action button (add / requested / accept incoming / friends).
enum FriendshipRelation { none, outgoingPending, incomingPending, friends }

/// One accepted friend on a profile.
class Friend {
  const Friend({
    required this.id,
    required this.nickname,
    required this.rating,
    required this.avatarUrl,
    required this.presence,
    required this.isMutual,
    this.title,
    this.challengePolicy = ChallengePolicy.everyone,
  });

  final int id;
  final String nickname;
  final int rating;
  final String? avatarUrl;
  final FriendPresence presence;
  final bool isMutual;

  /// FIDE-style playing title, when this friend has one.
  final String? title;

  /// Whether this friend takes challenges — the row gates its Challenge button
  /// on it rather than offering one the server will refuse.
  final ChallengePolicy challengePolicy;
}

/// One incoming friend request.
class FriendRequest {
  const FriendRequest({
    required this.userId,
    required this.nickname,
    required this.rating,
    required this.avatarUrl,
    required this.createdAt,
  });

  final int userId;
  final String nickname;
  final int rating;
  final String? avatarUrl;
  final DateTime createdAt;
}
