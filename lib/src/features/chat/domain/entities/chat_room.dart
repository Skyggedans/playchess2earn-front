import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_room.freezed.dart';

/// Which conversation a chat widget is showing.
///
/// A sealed union rather than an id plus a couple of flags: the private room is
/// keyed on an `int` and the arena has no spectators dimension, so the flags
/// would have to permit combinations that do not exist. It also turns the old
/// implicit rule — "a null game id means the private room" — into a switch the
/// analyzer checks.
///
/// Freezed gives value equality, which is what riverpod family keying needs;
/// build the same room the same way on every render or each frame subscribes
/// anew.
@Freezed(toJson: false, fromJson: false)
sealed class ChatRoom with _$ChatRoom {
  /// The players' room on a game board.
  const factory ChatRoom.game(String gameId) = GameChatRoom;

  /// The spectators' room on a game board — and what a tournament's "Board N"
  /// channel resolves to, since a board is a game being watched.
  const factory ChatRoom.spectators(String gameId) = SpectatorChatRoom;

  /// The arena-wide room on a tournament page.
  const factory ChatRoom.tournament(String tournamentId) = TournamentChatRoom;

  /// One 1:1 thread.
  ///
  /// Carries the viewer's id as well as the conversation's, because the read
  /// topic is a per-user subtree — that is what makes it authorized by the
  /// server's existing own-destination rule instead of needing a new one.
  ///
  /// This replaces an earlier `private(userId)` room rather than sitting beside
  /// it: that one addressed `/user/{id}/chat`, a STOMP prefix `WebSocketConfig`
  /// says in writing it does not register, so it never worked and leaving it
  /// there was leaving a working-looking inbox that never had been.
  const factory ChatRoom.direct(int conversationId, int viewerId) =
      DirectChatRoom;
}
