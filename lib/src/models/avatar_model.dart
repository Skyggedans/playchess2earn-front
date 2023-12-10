import 'package:freezed_annotation/freezed_annotation.dart';

part 'avatar_model.freezed.dart';
part 'avatar_model.g.dart';

AvatarModel deserializeAvatarModel(Map<String, dynamic> json) =>
    AvatarModel.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
)
class AvatarModel with _$AvatarModel {
  const factory AvatarModel({
    required String avatarUrl,
  }) = _AvatarModel;

  factory AvatarModel.fromJson(Map<String, dynamic> json) =>
      _$AvatarModelFromJson(json);
}
