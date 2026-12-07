import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/admin/data/models/user_roles_models.dart';
import 'package:retrofit/retrofit.dart';

part 'user_roles_api.g.dart';

/// `/admin/users/**` — ADMIN only on the server (EG-827).
@RestApi()
abstract class UserRolesApi {
  factory UserRolesApi(Dio dio, {String baseUrl}) = _UserRolesApi;

  @GET('/admin/users')
  Future<List<AccountRolesModel>> find(
    @Query('nickname') String nickname, {
    @Query('backer') bool? backer,
  });

  @PUT('/admin/users/{userId}/roles/{role}')
  Future<AccountRolesModel> grant(@Path() int userId, @Path() String role);

  @DELETE('/admin/users/{userId}/roles/{role}')
  Future<AccountRolesModel> revoke(@Path() int userId, @Path() String role);

  @GET('/admin/users/role-changes')
  Future<List<RoleChangeModel>> changes(@Query('limit') int limit);
}
