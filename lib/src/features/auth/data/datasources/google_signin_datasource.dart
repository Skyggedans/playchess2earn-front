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

class GoogleSignInDataSource {
  Future<SignInResponse> signIn() async {
    try {
      return await _authenticate();
    } on PlatformException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  Future<SignInResponse> _authenticate() async {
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

    final response = await FlutterWebAuth2.authenticate(
      url: url,
      callbackUrlScheme: !kIsWeb ? AppConfig.callbackurlscheme : 'pc2e',
    );

    final redirectUri = Uri.parse(response);

    return SignInResponse.fromJson(redirectUri.queryParameters);
  }
}
