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

    /// GM/IM/FM/CM, or another verified title — the same badge every other
    /// row carries. Null below CM, and from a server older than EG-775.
    String? title,
  }) = _Spectator;
}
