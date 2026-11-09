import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

/// Stands in for the browser leg of the flow: records what would have been
/// opened and answers with a canned callback URL, the way the popup does once
/// the server redirects it to `/auth.html`.
class _FakeBrowser {
  _FakeBrowser(this._callback);

  final Future<String> Function() _callback;

  String? launchedUrl;

  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) {
    launchedUrl = url;

    return _callback();
  }
}

GoogleSignInDataSource _landingOn(String callback) => GoogleSignInDataSource(
  authenticate: _FakeBrowser(() async => callback).authenticate,
);

void main() {
  group('the callback names the failure', () {
    test('an unverified Google e-mail is its own failure', () {
      expect(
        _landingOn('http://app/auth.html?error=EMAIL_NOT_VERIFIED').signIn(),
        throwsA(isA<ProviderEmailNotVerifiedException>()),
      );
    });

    test('a closed account is the same failure as on the password path', () {
      expect(
        _landingOn('http://app/auth.html?error=ACCOUNT_DISABLED').signIn(),
        throwsA(isA<AccountDisabledException>()),
      );
    });

    // The cause is the code itself — which is what tells this apart from the
    // no-token fallback below, whose cause is the whole callback URL.
    test('a code we do not know is unknown, not a crash', () {
      expect(
        _landingOn('http://app/auth.html?error=SOMETHING_ELSE').signIn(),
        throwsA(
          isA<UnknownAuthException>().having(
            (e) => e.cause,
            'cause',
            'SOMETHING_ELSE',
          ),
        ),
      );
    });

    test('backing out at Google reads as the user cancelling', () {
      expect(
        _landingOn('http://app/auth.html?error=access_denied').signIn(),
        throwsA(isA<SignInCancelledException>()),
      );
    });
  });

  group('the callback carries the tokens', () {
    test('both tokens are read off the query', () async {
      final response = await _landingOn(
        'http://app/auth.html?accessToken=a&refreshToken=r',
      ).signIn();

      expect(response.accessToken, 'a');
      expect(response.refreshToken, 'r');
    });

    // Where the server puts them now (EG-694): a fragment never reaches a
    // server, so the tokens stay out of access logs and Referer headers.
    test('both tokens are read off the fragment', () async {
      final response = await _landingOn(
        'http://app/auth.html#accessToken=a&refreshToken=r',
      ).signIn();

      expect(response.accessToken, 'a');
      expect(response.refreshToken, 'r');
    });

    test('a code in the fragment names the failure as in the query', () {
      expect(
        _landingOn('http://app/auth.html#error=ACCOUNT_DISABLED').signIn(),
        throwsA(isA<AccountDisabledException>()),
      );
    });

    // The JSON cast used to throw a bare TypeError here, which every layer
    // above reads as "unknown error" but none can log usefully.
    test('a callback with neither tokens nor a code is a typed unknown', () {
      expect(
        _landingOn('http://app/auth.html').signIn(),
        throwsA(isA<UnknownAuthException>()),
      );
    });
  });

  test('a closed OAuth window reads as the user backing out', () {
    final browser = _FakeBrowser(
      () async => throw PlatformException(code: 'CANCELED'),
    );

    expect(
      GoogleSignInDataSource(authenticate: browser.authenticate).signIn(),
      throwsA(isA<SignInCancelledException>()),
    );
  });

  test('the server is told which kind of device is asking', () async {
    final browser = _FakeBrowser(
      () async => 'http://app/auth.html?accessToken=a',
    );

    await GoogleSignInDataSource(authenticate: browser.authenticate).signIn();

    // 'web' in a browser, 'desktop' or 'mobile' elsewhere — which one a VM
    // test lands on depends on the host, so only the presence is asserted.
    expect(
      Uri.parse(browser.launchedUrl!).queryParameters,
      containsPair('device', isNotEmpty),
    );
  });
}
