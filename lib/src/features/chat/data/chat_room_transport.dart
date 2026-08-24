import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';

/// Where a room lives on the wire.
///
/// Written as plain interpolation rather than `sprintf` templates on purpose:
/// the tournament feature had two destinations built by string escape that
/// silently produced literals, and the indirection is what let them hide. Here
/// the strings sit in one exhaustive switch a test reads directly.
extension ChatRoomTransport on ChatRoom {
  /// The topic to subscribe to for live messages.
  String get readTopic => switch (this) {
    GameChatRoom(:final gameId) => '/topic/game/$gameId/chat',
    SpectatorChatRoom(:final gameId) => '/topic/game/$gameId/chat/spectators',
    TournamentChatRoom(:final tournamentId) =>
      '/topic/tournament/$tournamentId/chat',
    DirectChatRoom(:final conversationId, :final viewerId) =>
      '/topic/user/$viewerId/conversation/$conversationId',
  };

  /// The destination a new message is posted to. Always over the authorized
  /// channel — reading a public room is anonymous, posting never is.
  String get sendDestination => switch (this) {
    GameChatRoom(:final gameId) => '/app/game/$gameId/chat',
    SpectatorChatRoom(:final gameId) => '/app/game/$gameId/chat/spectators',
    TournamentChatRoom(:final tournamentId) =>
      '/app/tournament/$tournamentId/chat',
    DirectChatRoom(:final conversationId) =>
      '/app/conversation/$conversationId/chat',
  };

  /// Whether the read topic permits an anonymous subscriber.
  ///
  /// Game and arena rooms do — a guest watching a board or an arena sees the
  /// conversation. A direct thread does not, and reading it over the plain
  /// channel would get an ERROR frame that closes the whole connection.
  bool get isPublicRead => switch (this) {
    GameChatRoom() || SpectatorChatRoom() || TournamentChatRoom() => true,
    DirectChatRoom() => false,
  };

  /// Every room has a REST snapshot behind it now — a direct thread is stored
  /// like any other, so there is no room left that is relay-only.
  bool get hasHistory => true;
}
