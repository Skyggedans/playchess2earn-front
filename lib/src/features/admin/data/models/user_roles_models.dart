import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_roles_models.freezed.dart';
part 'user_roles_models.g.dart';

/// The back's `UserRolesDto` (EG-827).
@Freezed(copyWith: false, equal: false)
abstract class AccountRolesModel with _$AccountRolesModel {
  const factory AccountRolesModel({
    required int userId,
    required String nickname,
    @Default(<String>[]) List<String> roles,
  }) = _AccountRolesModel;

  factory AccountRolesModel.fromJson(Map<String, dynamic> json) =>
      _$AccountRolesModelFromJson(json);
}

/// The back's `UserRoleChangeDto`; [createdAt] is epoch milliseconds.
@Freezed(copyWith: false, equal: false)
abstract class RoleChangeModel with _$RoleChangeModel {
  const factory RoleChangeModel({
    required int id,
    required int actorUserId,
    String? actorNickname,
    required int targetUserId,
    String? targetNickname,
    required String role,
    required String action,
    required int createdAt,
  }) = _RoleChangeModel;

  factory RoleChangeModel.fromJson(Map<String, dynamic> json) =>
      _$RoleChangeModelFromJson(json);
}
