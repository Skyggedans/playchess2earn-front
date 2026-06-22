import 'package:freezed_annotation/freezed_annotation.dart';

part 'spectator.freezed.dart';

/// One authenticated spectator currently watching a game live.
@Freezed(toJson: false, fromJson: false)
abstract class Spectator with _$Spectator {
  const factory Spectator({
    required int userId,
    required String nickname,
    required int rating,
    String? avatarUrl,
  }) = _Spectator;
}
