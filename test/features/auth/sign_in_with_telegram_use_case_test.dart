import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/telegram_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_telegram_use_case.dart';

/// Signing in inside the Telegram Mini App (EG-849): the launch's initData is
/// redeemed for the same token pair a password sign-in gets.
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

class _FakeTelegramSignInRepository implements TelegramSignInRepository {
  _FakeTelegramSignInRepository(this._result);

  final (String, String?) Function(String initData) _result;

  String? sentInitData;

  @override
  Future<(String, String?)> signIn(String initData) async {
    sentInitData = initData;

    return _result(initData);
  }
}

void main() {
  test('redeems the initData and persists both tokens', () async {
    final tokens = _FakeTokenRepository();
    final repository = _FakeTelegramSignInRepository(
      (_) => ('access-1', 'refresh-1'),
    );

    await SignInWithTelegramUseCase(
      telegramSignInRepository: repository,
      tokenRepository: tokens,
    ).call('query_id=1&user=%7B%7D&auth_date=1&hash=ab');

    expect(
      repository.sentInitData,
      'query_id=1&user=%7B%7D&auth_date=1&hash=ab',
    );
    expect(tokens.access, 'access-1');
    expect(tokens.refresh, 'refresh-1');
  });

  test('a refused initData leaves no token behind and rethrows', () async {
    final tokens = _FakeTokenRepository()..access = 'stale';
    final repository = _FakeTelegramSignInRepository(
      (_) => throw StateError('401'),
    );

    await expectLater(
      SignInWithTelegramUseCase(
        telegramSignInRepository: repository,
        tokenRepository: tokens,
      ).call('forged'),
      throwsStateError,
    );

    expect(tokens.access, isNull);
    expect(tokens.clearAllCount, 1);
  });
}
