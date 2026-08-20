import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/wallet_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_wallet_use_case.dart';

class _FakeTokenRepository implements TokenRepository {
  String? access;
  String? refresh;
  int clearAllCount = 0;

  @override
  Future<String?> get accessToken async => access;

  @override
  Future<String?> get refreshToken async => refresh;

  @override
  Future<void> setAccessToken(String token) async => access = token;

  @override
  Future<void> setRefreshToken(String token) async => refresh = token;

  @override
  Future<void> clearAccessToken() async => access = null;

  @override
  Future<void> clearRefreshToken() async => refresh = null;

  @override
  Future<void> clearAllTokens() async {
    clearAllCount++;
    access = null;
    refresh = null;
  }
}

class _FakeWalletSignInRepository implements WalletSignInRepository {
  _FakeWalletSignInRepository(this._result);

  final (String, String?) Function() _result;

  @override
  Future<(String, String?)> signIn() async => _result();
}

void main() {
  test('persists both tokens on success', () async {
    final tokens = _FakeTokenRepository();

    await SignInWithWalletUseCase(
      walletSignInRepository: _FakeWalletSignInRepository(
        () => ('access-1', 'refresh-1'),
      ),
      tokenRepository: tokens,
    ).call();

    expect(tokens.access, 'access-1');
    expect(tokens.refresh, 'refresh-1');
  });

  test(
    'a session with no refresh token writes only the access token',
    () async {
      final tokens = _FakeTokenRepository();

      await SignInWithWalletUseCase(
        walletSignInRepository: _FakeWalletSignInRepository(
          () => ('access-1', null),
        ),
        tokenRepository: tokens,
      ).call();

      expect(tokens.access, 'access-1');
      expect(tokens.refresh, isNull);
    },
  );

  // A half-written session is worse than none: the app would look signed in and
  // 401 on its first real request.
  test('a failure clears everything and rethrows', () async {
    final tokens = _FakeTokenRepository()..access = 'stale';

    await expectLater(
      SignInWithWalletUseCase(
        walletSignInRepository: _FakeWalletSignInRepository(
          () => throw const WalletProviderException('nope'),
        ),
        tokenRepository: tokens,
      ).call(),
      throwsA(isA<WalletProviderException>()),
    );

    expect(tokens.clearAllCount, 1);
    expect(tokens.access, isNull);
  });

  test('a declined signature is still a clean slate', () async {
    final tokens = _FakeTokenRepository();

    await expectLater(
      SignInWithWalletUseCase(
        walletSignInRepository: _FakeWalletSignInRepository(
          () => throw const WalletSignatureRejectedException(),
        ),
        tokenRepository: tokens,
      ).call(),
      throwsA(isA<WalletSignatureRejectedException>()),
    );

    expect(tokens.clearAllCount, 1);
  });
}
