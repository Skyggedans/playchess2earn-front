/// The STOMP destinations the sponsor feature subscribes to.
///
/// Behind a function rather than inline for the reason the tournament topics
/// are: a literal that was escaped (`'/topic/user/\$id/missions'`) subscribes
/// to a topic that does not exist, and a SUBSCRIBE the server denies closes the
/// whole STOMP connection, taking the notifications and the running games down
/// with it.
abstract final class MissionTopics {
  /// The signed-in player's own mission channel — progress, collectable,
  /// paid, and the fund of a mission they hold. Guarded server-side so only
  /// its owner may subscribe.
  static String user(int userId) => '/topic/user/$userId/missions';
}
