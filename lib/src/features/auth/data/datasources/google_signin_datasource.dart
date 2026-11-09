import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

/// The browser leg of the OAuth flow: opens [url], waits for the popup to land
/// on the callback page and resolves with that page's full URL.
///
/// Shaped like [FlutterWebAuth2.authenticate] so the real thing is the default
/// and a test can hand in a canned callback instead of a browser.
typedef WebAuthenticate =
    Future<String> Function({
      required String url,
      required String callbackUrlScheme,
    });

class GoogleSignInDataSource {
  GoogleSignInDataSource({this._authenticate = FlutterWebAuth2.authenticate});

  final WebAuthenticate _authenticate;

  Future<SignInResponse> signIn() async {
    try {
      return await _run();
    } on PlatformException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  Future<SignInResponse> _run() async {
    String device = 'web';

    if (!kIsWeb) {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        device = 'desktop';
      } else if (Platform.isAndroid || Platform.isIOS) {
        device = 'mobile';
      }
    }

    final params = <String, String>{'device': device};

    if (kDebugMode && kIsWeb) {
      final origin = currentWebOrigin();

      if (origin != null) {
        params['redirect_uri'] = '$origin/auth.html';
      }
    }

    final url = Uri.parse(
      AppConfig.googleauthurl,
    ).replace(queryParameters: params).toString();

    final callback = await _authenticate(
      url: url,
      callbackUrlScheme: !kIsWeb ? AppConfig.callbackurlscheme : 'pc2e',
    );

    return _parseCallback(callback);
  }

  /// The popup lands on the same page whether the sign-in worked or not — it
  /// has no other way to report back to the opener — so it carries either the
  /// tokens or an `error` code, never both.
  ///
  /// In the fragment, where the server puts them (EG-694): a fragment never
  /// reaches a server, so the tokens stay out of access logs and Referer
  /// headers. The query is still read, for a server that has not moved yet and
  /// for the desktop loopback, whose local listener never sees a fragment.
  SignInResponse _parseCallback(String callback) {
    final uri = Uri.parse(callback);
    final query = {
      ...uri.queryParameters,
      if (uri.fragment.isNotEmpty) ...Uri.splitQueryString(uri.fragment),
    };

    final code = query['error'];

    if (code != null) throw AuthErrorMapper.fromOAuthCallbackError(code);

    // A callback with neither is a broken redirect. Letting the JSON cast throw
    // its own TypeError here reads the same to the user ("unknown error") but
    // is untyped, and untyped is exactly what must never leave a data source.
    final accessToken = query['accessToken'];

    if (accessToken == null || accessToken.isEmpty) {
      throw UnknownAuthException(callback);
    }

    return SignInResponse.fromJson(query);
  }
}
