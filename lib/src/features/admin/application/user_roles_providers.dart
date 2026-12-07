import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/admin/data/api/user_roles_api.dart';
import 'package:playchess2earn/src/features/admin/data/repositories/user_roles_repository_impl.dart';
import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/errors/role_change_exception.dart';
import 'package:playchess2earn/src/features/admin/domain/repositories/user_roles_repository.dart';
import 'package:playchess2earn/src/features/admin/domain/usecases/user_roles_use_cases.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_roles_providers.g.dart';

/// ADMIN only on the server, so always the authorized client.
@riverpod
UserRolesRepository userRolesRepository(Ref ref) => UserRolesRepositoryImpl(
  api: UserRolesApi(
    ref.watch(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  ),
);

@riverpod
FindAccountsUseCase findAccountsUseCase(Ref ref) =>
    FindAccountsUseCase(repository: ref.watch(userRolesRepositoryProvider));

@riverpod
GrantRoleUseCase grantRoleUseCase(Ref ref) =>
    GrantRoleUseCase(repository: ref.watch(userRolesRepositoryProvider));

@riverpod
RevokeRoleUseCase revokeRoleUseCase(Ref ref) =>
    RevokeRoleUseCase(repository: ref.watch(userRolesRepositoryProvider));

@riverpod
GetRoleChangesUseCase getRoleChangesUseCase(Ref ref) =>
    GetRoleChangesUseCase(repository: ref.watch(userRolesRepositoryProvider));

/// A refusal is the server's answer, not a hiccup; anything else is retried
/// a few times.
Duration? userRolesRetry(int retryCount, Object error) {
  if (error is RoleChangeException && error.refusal != .failed) return null;

  return retryCount >= 3 ? null : Duration(milliseconds: 400 << retryCount);
}

/// The accounts whose nickname starts with [nickname].
@Riverpod(retry: userRolesRetry)
Future<List<AccountRoles>> accountSearch(
  Ref ref,
  String nickname, {
  bool isBacker = false,
}) => ref.watch(findAccountsUseCaseProvider).call(nickname, isBacker: isBacker);

/// The newest role changes, for the audit list under the search.
@Riverpod(retry: userRolesRetry)
Future<List<RoleChange>> roleChanges(Ref ref) =>
    ref.watch(getRoleChangesUseCaseProvider).call();
