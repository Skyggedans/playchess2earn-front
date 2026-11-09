import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/refresh_tokens_use_case.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';

/// A refresh signs the player out only when the server refuses it (EG-710).
///
/// Every failure used to clear both tokens -- a dropped connection, a timeout,
/// a 5xx while a deploy restarts the replicas -- so a player whose access token
/// expired while the Wi-Fi blinked had to sign in again.
void main() {
  late _Tokens tokens;

  setUp(() => tokens = _Tokens());

  RefreshTokensUseCase useCase(Object failure) => RefreshTokensUseCase(
    signInRepository: _FailingSignIn(failure),
    tokenRepository: tokens,
    isTokenExpired: (_) => false,
  );

  for (final status in [400, 401, 403]) {
    test('a $status from the server is a refusal: the tokens go', () async {
      await expectLater(useCase(_response(status))(), throwsA(anything));

      expect(tokens.isCleared, isTrue);
    });
  }

  for (final (name, failure) in [
    ('no connection', _transport(.connectionError)),
    ('a timeout', _transport(.receiveTimeout)),
    ('a 502 while a replica restarts', _response(502)),
  ]) {
    test('$name is no verdict: the tokens stay', () async {
      await expectLater(
        useCase(failure)(),
        throwsA(isA<SessionRefreshUnavailable>()),
      );

      expect(tokens.isCleared, isFalse);
    });
  }
}

final _request = RequestOptions(path: '/auth/token');

DioException _transport(DioExceptionType type) =>
    DioException(requestOptions: _request, type: type);

DioException _response(int status) => DioException(
  requestOptions: _request,
  type: .badResponse,
  response: Response<Object?>(requestOptions: _request, statusCode: status),
);

class _FailingSignIn extends Fake implements SignInRepository {
  _FailingSignIn(this._failure);

  final Object _failure;

  @override
  Future<(String, String?)> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) async => throw _failure;
}

class _Tokens extends Fake implements TokenRepository {
  bool isCleared = false;

  @override
  Future<String?> get accessToken async => isCleared ? null : 'access';

  @override
  Future<String?> get refreshToken async => isCleared ? null : 'refresh';

  @override
  Future<void> clearAllTokens() async => isCleared = true;
}
