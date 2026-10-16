import 'package:freezed_annotation/freezed_annotation.dart';

part 'player_suggestion.freezed.dart';

/// One player offered while somebody types a nickname — the two things a
/// picker draws, without the leaderboard's statistics.
@Freezed(fromJson: false, toJson: false)
abstract class PlayerSuggestion with _$PlayerSuggestion {
  const factory PlayerSuggestion({
    required String nickname,
    required String? avatarUrl,
  }) = _PlayerSuggestion;
}
