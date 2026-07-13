import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password_use_case.dart';

class _FakeTokenRepository implements TokenRepository {
  String? savedAccess;
  String? savedRefresh;
  bool didClear = false;

  @override
  Future<void> setAccessToken(String token) async {
    savedAccess = token;
  }

  @override
  Future<void> setRefreshToken(String token) async {
    savedRefresh = token;
  }

  @override
  Future<void> clearAllTokens() async {
    didClear = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _FakeGoogleSignInRepository implements GoogleSignInRepository {
  _FakeGoogleSignInRepository(this._result);

  final (String, String?) Function() _result;

  @override
  Future<(String accessToken, String? refreshToken)> signIn() async =>
      _result();
}

class _FakeSignInRepository implements SignInRepository {
  _FakeSignInRepository(this._result);

  final (String, String?) Function(String, String) _result;

  (String userName, String password)? received;

  @override
  Future<(String accessToken, String? refreshToken)> signIn(
    String userName,
    String password,
  ) async {
    received = (userName, password);

    return _result(userName, password);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  group('SignInWithGoogleUseCase', () {
    test('persists both tokens from the OAuth response', () async {
      final tokens = _FakeTokenRepository();

      await SignInWithGoogleUseCase(
        googleSignInRepository: _FakeGoogleSignInRepository(
          () => ('acc', 'ref'),
        ),
        tokenRepository: tokens,
      ).call();

      expect(tokens.savedAccess, 'acc');
      expect(tokens.savedRefresh, 'ref');
      expect(tokens.didClear, isFalse);
    });

    test(
      'persists only the access token when no refresh token comes back',
      () async {
        final tokens = _FakeTokenRepository();

        await SignInWithGoogleUseCase(
          googleSignInRepository: _FakeGoogleSignInRepository(
            () => ('acc', null),
          ),
          tokenRepository: tokens,
        ).call();

        expect(tokens.savedAccess, 'acc');
        expect(tokens.savedRefresh, isNull);
      },
    );

    test('clears tokens and rethrows when the OAuth flow fails', () async {
      final tokens = _FakeTokenRepository();

      await expectLater(
        SignInWithGoogleUseCase(
          googleSignInRepository: _FakeGoogleSignInRepository(
            () => throw Exception('oauth failed'),
          ),
          tokenRepository: tokens,
        ).call(),
        throwsA(isA<Exception>()),
      );

      expect(tokens.didClear, isTrue);
    });
  });

  group('SignInWithPasswordUseCase', () {
    test('forwards credentials and persists the returned tokens', () async {
      final tokens = _FakeTokenRepository();
      final signIn = _FakeSignInRepository((_, _) => ('acc', 'ref'));

      await SignInWithPasswordUseCase(
        signInRepository: signIn,
        tokenRepository: tokens,
      ).call('alex', 'secret');

      expect(signIn.received, ('alex', 'secret'));
      expect(tokens.savedAccess, 'acc');
      expect(tokens.savedRefresh, 'ref');
    });
  });
}
