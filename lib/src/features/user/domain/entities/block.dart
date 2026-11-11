/// One player the viewer has blocked — enough to draw a row and to unblock.
class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.nickname,
    required this.rating,
    this.avatarUrl,
  });

  final int id;
  final String nickname;
  final int rating;
  final String? avatarUrl;
}
