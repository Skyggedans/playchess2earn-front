import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/telegram_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_telegram_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Opening the Mini App is the whole sign-in (EG-849): with no session on the
/// device, the app redeems the launch's initData by itself, and the player is
/// in without seeing a sign-in page — Google's OAuth would refuse to run in
/// Telegram's webview anyway.
class _FakeTokenRepository implements TokenRepository {
  String? access;
  String? refresh;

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
    access = null;
    refresh = null;
  }
}

class _FakeTelegramSignInRepository implements TelegramSignInRepository {
  _FakeTelegramSignInRepository({this.isRefusing = false});

  final bool isRefusing;
  int calls = 0;

  @override
  Future<(String, String?)> signIn(String initData) async {
    calls++;

    if (isRefusing) throw StateError('401');

    return ('access-tg', 'refresh-tg');
  }
}

class _FakeUserRepository implements UserRepository {
  @override
  Future<User> getCurrent() async => const User(id: 7, nickname: 'ann_lee');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container({
  required _FakeTokenRepository tokens,
  required _FakeTelegramSignInRepository telegram,
  required String? initData,
}) {
  final container = ProviderContainer(
    overrides: [
      telegramInitDataProvider.overrideWithValue(initData),
      tokenRepositoryProvider.overrideWithValue(tokens),
      signInWithTelegramUseCaseProvider.overrideWithValue(
        SignInWithTelegramUseCase(
          telegramSignInRepository: telegram,
          tokenRepository: tokens,
        ),
      ),
      getCurrentUserUseCaseProvider.overrideWithValue(
        GetCurrentUserUseCase(userRepository: _FakeUserRepository()),
      ),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

Future<User?> _settledUser(ProviderContainer container) async {
  final subscription = container.listen(authControllerProvider, (_, _) {});

  addTearDown(subscription.close);

  await container.read(authControllerProvider.future);
  // The sign-in invalidates the token state, which rebuilds the controller.
  await Future<void>.delayed(const Duration(milliseconds: 16));

  return container.read(authControllerProvider.future);
}

void main() {
  test('inside Telegram with no session, the app signs in by itself', () async {
    final tokens = _FakeTokenRepository();
    final telegram = _FakeTelegramSignInRepository();
    final container = _container(
      tokens: tokens,
      telegram: telegram,
      initData: 'auth_date=1&hash=ab',
    );

    final user = await _settledUser(container);

    expect(telegram.calls, 1);
    expect(tokens.access, 'access-tg');
    expect(user?.nickname, 'ann_lee');
  });

  test('a session already on the device is kept, not re-signed', () async {
    final tokens = _FakeTokenRepository()..access = 'access-old';
    final telegram = _FakeTelegramSignInRepository();
    final container = _container(
      tokens: tokens,
      telegram: telegram,
      initData: 'auth_date=1&hash=ab',
    );

    final user = await _settledUser(container);

    expect(telegram.calls, 0);
    expect(user?.nickname, 'ann_lee');
  });

  test('outside Telegram a guest stays a guest', () async {
    final tokens = _FakeTokenRepository();
    final telegram = _FakeTelegramSignInRepository();
    final container = _container(
      tokens: tokens,
      telegram: telegram,
      initData: null,
    );

    final user = await _settledUser(container);

    expect(telegram.calls, 0);
    expect(user, isNull);
  });

  test('a refused initData leaves a guest rather than an error', () async {
    final tokens = _FakeTokenRepository();
    final telegram = _FakeTelegramSignInRepository(isRefusing: true);
    final container = _container(
      tokens: tokens,
      telegram: telegram,
      initData: 'forged',
    );

    final user = await _settledUser(container);

    expect(telegram.calls, 1);
    expect(user, isNull);
    expect(container.read(authControllerProvider).hasError, isFalse);
  });
}
