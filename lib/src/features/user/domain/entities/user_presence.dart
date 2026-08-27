import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_presence.freezed.dart';

/// Whether an account is at the board, and when it last was.
///
/// Null on a [User] means the viewer may not see it — the account's online
/// visibility does not admit them — and is NOT the same as being offline. The
/// profile draws nothing at all for a null and "Last seen …" for an offline
/// one; collapsing the two would turn a privacy setting into a statement about
/// somebody's evening.
///
/// [lastSeenAt] is null while [isOnline] is true, on purpose: the server stamps
/// on connect as well as on disconnect, so for a connected account the stamp is
/// when their newest session opened — "last seen 20 minutes ago" under a green
/// dot reads as a contradiction.
@Freezed(fromJson: false, toJson: false)
abstract class UserPresence with _$UserPresence {
  const factory UserPresence({required bool isOnline, DateTime? lastSeenAt}) =
      _UserPresence;
}
