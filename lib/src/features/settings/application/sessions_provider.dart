import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/settings/data/api/sessions_api.dart';
import 'package:playchess2earn/src/features/settings/data/repositories/sessions_repository_impl.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/sessions_repository.dart';
import 'package:playchess2earn/src/features/settings/domain/usecases/get_active_sessions_use_case.dart';
import 'package:playchess2earn/src/features/settings/domain/usecases/revoke_session_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sessions_provider.g.dart';

@riverpod
SessionsRepository sessionsRepository(Ref ref) => SessionsRepositoryImpl(
  api: SessionsApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetActiveSessionsUseCase getActiveSessionsUseCase(Ref ref) =>
    GetActiveSessionsUseCase(repository: ref.read(sessionsRepositoryProvider));

@riverpod
RevokeSessionUseCase revokeSessionUseCase(Ref ref) =>
    RevokeSessionUseCase(repository: ref.read(sessionsRepositoryProvider));

/// The signed-in user's active login sessions, newest activity first.
///
/// Access tokens minted before this feature shipped carry no session id, so the
/// current device would be missing from the list and never flagged "This device"
/// (no row exists for it yet). When the current token has no `sid`, refresh once
/// first — the backend mints a session on refresh — so the current device shows.
@riverpod
Future<List<ActiveSession>> activeSessions(Ref ref) async {
  final token = ref.read(sessionAccessTokenProvider);

  if (token != null && !_hasSessionId(token)) {
    await ref.read(sessionGatewayProvider).refreshAccessToken();
  }

  return ref.read(getActiveSessionsUseCaseProvider).call();
}

bool _hasSessionId(String token) {
  try {
    return JwtDecoder.decode(token).containsKey('sid');
  } catch (_) {
    return true;
  }
}

/// Session mutations (revoke); refreshes the list so the revoked device drops off.
///
/// keepAlive: `revoke` is fired from `ref.read(...notifier)` with no listener, so
/// an autoDispose notifier would be disposed before the awaited request completes
/// — making the post-await `ref.invalidate` a no-op. See `FriendActions`.
@Riverpod(keepAlive: true)
class SessionActions extends _$SessionActions {
  @override
  void build() {}

  Future<void> revoke(String id) async {
    await ref.read(revokeSessionUseCaseProvider).call(id: id);

    ref.invalidate(activeSessionsProvider);
  }
}
