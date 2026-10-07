import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_out_use_case.dart';

/// The device's stored tokens, writing what happens to [_events].
class _FakeTokenRepository implements TokenRepository {
  _FakeTokenRepository(this._events, {this.storedAccess, this.storedRefresh});

  final List<String> _events;

  String? storedAccess;
  String? storedRefresh;

  @override
  Future<String?> get accessToken async => storedAccess;

  @override
  Future<String?> get refreshToken async => storedRefresh;

  @override
  Future<void> clearAllTokens() async {
    _events.add('clear');
    storedAccess = null;
    storedRefresh = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// The server's sign-out, failing with [_failure] when given one.
class _FakeSignInRepository implements SignInRepository {
  _FakeSignInRepository(this._events, {this._failure});

  final List<String> _events;
  final Exception? _failure;

  (String?, String?)? sent;

  @override
  Future<void> signOut({String? accessToken, String? refreshToken}) async {
    _events.add('signOut');
    sent = (accessToken, refreshToken);

    final failure = _failure;

    if (failure != null) throw failure;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  late List<String> events;

  setUp(() => events = []);

  SignOutUseCase useCase(
    _FakeTokenRepository tokens,
    _FakeSignInRepository server,
  ) => SignOutUseCase(signInRepository: server, tokenRepository: tokens);

  // EG-538: signing out used to forget the tokens and tell nobody, so a copy
  // of them kept working for as long as the refresh token lasted.
  test(
    'tells the server the stored tokens, so it ends their session, and forgets them',
    () async {
      final tokens = _FakeTokenRepository(
        events,
        storedAccess: 'acc',
        storedRefresh: 'ref',
      );

      final server = _FakeSignInRepository(events);

      await useCase(tokens, server).call();

      expect(server.sent, ('acc', 'ref'));
      expect(tokens.storedAccess, isNull);
      expect(tokens.storedRefresh, isNull);
    },
  );

  test(
    'forgets the tokens before it calls, so a tab closed mid-call has forgotten them too',
    () async {
      final tokens = _FakeTokenRepository(
        events,
        storedAccess: 'acc',
        storedRefresh: 'ref',
      );

      await useCase(tokens, _FakeSignInRepository(events)).call();

      expect(events, ['clear', 'signOut']);
    },
  );

  test('sends the refresh token alone when the access token is gone', () async {
    final tokens = _FakeTokenRepository(events, storedRefresh: 'ref');
    final server = _FakeSignInRepository(events);

    await useCase(tokens, server).call();

    expect(server.sent, (null, 'ref'));
  });

  test('offline, the device is signed out all the same', () async {
    final tokens = _FakeTokenRepository(
      events,
      storedAccess: 'acc',
      storedRefresh: 'ref',
    );

    final server = _FakeSignInRepository(
      events,
      failure: NetworkException(
        DioException(
          requestOptions: RequestOptions(path: '/auth/logout'),
          type: .connectionError,
        ),
      ),
    );

    await expectLater(useCase(tokens, server).call(), completes);

    expect(events, ['clear', 'signOut']);
    expect(tokens.storedRefresh, isNull);
  });

  test('a refusal from the server signs the device out all the same', () async {
    final tokens = _FakeTokenRepository(
      events,
      storedAccess: 'acc',
      storedRefresh: 'ref',
    );

    final server = _FakeSignInRepository(
      events,
      failure: const InvalidCredentialsException(),
    );

    await expectLater(useCase(tokens, server).call(), completes);

    expect(events, ['clear', 'signOut']);
    expect(tokens.storedRefresh, isNull);
  });

  test('a device holding no tokens signs out without a call', () async {
    final tokens = _FakeTokenRepository(events);

    await useCase(tokens, _FakeSignInRepository(events)).call();

    expect(events, ['clear']);
  });
}
