import 'package:flutter/foundation.dart';

/// A nickname that can be @-mentioned in the chat, with optional avatar/rating
/// shown in the autocomplete. Supplied by the host (e.g. the game's players, or
/// a tournament roster) and merged with the people who have already posted.
@immutable
class ChatMentionCandidate {
  const ChatMentionCandidate({
    required this.nickname,
    this.avatarUrl,
    this.rating,
  });

  final String nickname;
  final String? avatarUrl;
  final int? rating;

  @override
  bool operator ==(Object other) =>
      other is ChatMentionCandidate && other.nickname == nickname;

  @override
  int get hashCode => nickname.hashCode;
}
