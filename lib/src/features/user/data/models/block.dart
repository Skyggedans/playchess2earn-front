import 'package:freezed_annotation/freezed_annotation.dart';

part 'block.freezed.dart';
part 'block.g.dart';

/// One player the viewer has blocked — mirrors the backend `BlockedUserDto`.
@Freezed(copyWith: false, equal: false)
abstract class BlockedUserModel with _$BlockedUserModel {
  const factory BlockedUserModel({
    required int id,
    required String nickname,
    @Default(0) int rating,
    String? avatarUrl,
  }) = _BlockedUserModel;

  factory BlockedUserModel.fromJson(Map<String, dynamic> json) =>
      _$BlockedUserModelFromJson(json);
}
