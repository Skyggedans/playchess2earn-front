import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

final _request = RequestOptions(path: '/auth/login');

DioException _response(int status, [Object? body]) => DioException(
  requestOptions: _request,
  type: .badResponse,
  response: Response<Object?>(
    requestOptions: _request,
    statusCode: status,
    data: body,
  ),
);

Object _coded(int status, String code) =>
    _response(status, {'code': status, 'message': 'nope', 'error': code});

void main() {
  group('the machine code decides, whatever the status says', () {
    // Two refusals share 403 and mean different screens: one has a link to
    // re-send, the other has nothing to retry.
    test('EMAIL_NOT_CONFIRMED is not a credentials failure', () {
      expect(
        AuthErrorMapper.map(_coded(403, 'EMAIL_NOT_CONFIRMED')),
        isA<EmailNotConfirmedException>(),
      );
    });

    test('ACCOUNT_DISABLED is not a credentials failure', () {
      expect(
        AuthErrorMapper.map(_coded(403, 'ACCOUNT_DISABLED')),
        isA<AccountDisabledException>(),
      );
    });

    test('a duplicate e-mail is told apart from a duplicate username', () {
      expect(
        AuthErrorMapper.map(_coded(409, 'EMAIL_TAKEN')),
        isA<EmailAlreadyInUseException>(),
      );
      expect(
        AuthErrorMapper.map(_coded(409, 'NICKNAME_TAKEN')),
        isA<NicknameAlreadyInUseException>(),
      );
    });

    test('an expired link is told apart from a bogus one', () {
      expect(
        AuthErrorMapper.map(_coded(410, 'TOKEN_EXPIRED')),
        isA<ExpiredTokenException>(),
      );
      expect(
        AuthErrorMapper.map(_coded(404, 'TOKEN_INVALID')),
        isA<InvalidTokenException>(),
      );
    });
  });

  group('field errors', () {
    test('a rejected password is named, not lumped into "bad request"', () {
      final error = _response(400, {
        'code': 400,
        'message': 'Bad request',
        'fieldErrors': ['password.weak'],
      });

      expect(AuthErrorMapper.map(error), isA<WeakPasswordException>());
    });

    test('a 400 about some other field stays a credentials failure', () {
      final error = _response(400, {
        'code': 400,
        'message': 'Bad request',
        'fieldErrors': ['email.notEmail'],
      });

      expect(AuthErrorMapper.map(error), isA<InvalidCredentialsException>());
    });
  });

  group('falls back to the status when the server names no reason', () {
    test('401 is a credentials failure', () {
      expect(
        AuthErrorMapper.map(_response(401)),
        isA<InvalidCredentialsException>(),
      );
    });

    test('5xx is a server failure', () {
      expect(AuthErrorMapper.map(_response(503)), isA<ServerException>());
    });

    test('a bare 409 is still a duplicate', () {
      expect(
        AuthErrorMapper.map(_response(409)),
        isA<EmailAlreadyInUseException>(),
      );
    });

    // The server budgets sign-in, sign-up and the account mails (EG-695).
    // "Wrong password" would be the wrong advice: the next try is refused
    // whatever is typed.
    test('429 is too many attempts, not a credentials failure', () {
      expect(
        AuthErrorMapper.map(
          _response(429, {'code': 429, 'message': 'Too many attempts'}),
        ),
        isA<TooManyAttemptsException>(),
      );
    });
  });

  group('bodies we did not write', () {
    // A 4xx from a proxy or an nginx error page carries HTML here. Assuming a
    // map would throw inside the mapper — the one place that must never fail.
    test('an HTML error page does not break the mapper', () {
      expect(
        AuthErrorMapper.map(_response(403, '<html>Forbidden</html>')),
        isA<InvalidCredentialsException>(),
      );
    });

    test('a null body does not break the mapper', () {
      expect(
        AuthErrorMapper.map(_response(404)),
        isA<InvalidCredentialsException>(),
      );
    });

    test('an unknown error code falls through to the status', () {
      expect(
        AuthErrorMapper.map(_coded(403, 'SOMETHING_NEW')),
        isA<InvalidCredentialsException>(),
      );
    });
  });

  group('transport failures', () {
    test('a timeout is a network failure, not a rejection', () {
      expect(
        AuthErrorMapper.map(
          DioException(requestOptions: _request, type: .connectionTimeout),
        ),
        isA<NetworkException>(),
      );
    });

    test('no response at all is a network failure', () {
      expect(
        AuthErrorMapper.map(
          DioException(requestOptions: _request, type: .unknown),
        ),
        isA<NetworkException>(),
      );
    });

    test('a cancelled request reads as the user backing out', () {
      expect(
        AuthErrorMapper.map(
          DioException(requestOptions: _request, type: .cancel),
        ),
        isA<SignInCancelledException>(),
      );
    });

    test('a closed OAuth window reads as the user backing out', () {
      expect(
        AuthErrorMapper.map(PlatformException(code: 'CANCELED')),
        isA<SignInCancelledException>(),
      );
    });
  });

  test('an already-typed error passes through untouched', () {
    const original = AccountDisabledException();

    expect(identical(AuthErrorMapper.map(original), original), isTrue);
  });

  group('the code on the OAuth callback URL', () {
    // Google vouches for the account but not the address; there is no link of
    // ours to re-send, so this must not collapse into EMAIL_NOT_CONFIRMED.
    test('an unverified provider e-mail is its own failure', () {
      expect(
        AuthErrorMapper.fromOAuthCallbackError('EMAIL_NOT_VERIFIED'),
        isA<ProviderEmailNotVerifiedException>(),
      );
    });

    test('a closed account is the same failure as over HTTP', () {
      expect(
        AuthErrorMapper.fromOAuthCallbackError('ACCOUNT_DISABLED'),
        isA<AccountDisabledException>(),
      );
    });

    // Google's word for Cancel on the consent screen; nothing went wrong.
    test('backing out at Google reads as a cancellation', () {
      expect(
        AuthErrorMapper.fromOAuthCallbackError('access_denied'),
        isA<SignInCancelledException>(),
      );
    });

    // No status to fall back on here — the URL carries only the code.
    test('an unknown code is unknown, and keeps the code for the log', () {
      final error = AuthErrorMapper.fromOAuthCallbackError('OAUTH_FAILED');

      expect(error, isA<UnknownAuthException>());
      expect(error.cause, 'OAUTH_FAILED');
    });
  });
}
