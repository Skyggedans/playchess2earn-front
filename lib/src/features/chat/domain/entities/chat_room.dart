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

  /// The 1:1 inbox, keyed on the signed-in user.
  const factory ChatRoom.private(int userId) = PrivateChatRoom;
}
