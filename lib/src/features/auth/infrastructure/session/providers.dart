import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/src/features/auth/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

class _AuthSessionGateway implements SessionGateway {
  _AuthSessionGateway(this._ref);

  final Ref _ref;

  @override
  String? get accessToken => _ref.read(accessTokenStateProvider).value;

  @override
  Future<String?> readAccessToken() =>
      _ref.read(accessTokenStateProvider.future);

  @override
  Future<String?> refreshAccessToken() async {
    await _ref.read(accessTokenStateProvider.notifier).refreshTokens();

    return _ref.read(accessTokenStateProvider).value;
  }

  @override
  Future<String?> refreshIfExpired() async {
    final state = _ref.read(accessTokenStateProvider);

    if (state.hasError || !state.hasValue) return null;

    final token = state.value;

    if (token == null || !JwtDecoder.isExpired(token)) return token;

    try {
      await _ref.read(accessTokenStateProvider.notifier).refreshTokens();
    } on SessionRefreshUnavailable {
      // No verdict yet (EG-710): the socket retries with what it has.
      return token;
    }

    return _ref.read(accessTokenStateProvider).value;
  }

  @override
  Future<void> clearSession() =>
      _ref.read(accessTokenStateProvider.notifier).clearTokens();
}

/// Concrete `SessionGateway` backed by the auth feature's token state.
/// The composition root overrides `sessionGatewayProvider` to delegate here.
@Riverpod(keepAlive: true)
SessionGateway authSessionGateway(Ref ref) => _AuthSessionGateway(ref);

/// Reactive auth token snapshot used to rebuild connected transports.
@riverpod
String? authSessionAccessToken(Ref ref) =>
    ref.watch(accessTokenStateProvider).value;
