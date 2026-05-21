import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';

class GoogleSignInRepository {
  GoogleSignInRepository(this.ref);

  final Ref ref;

  Future<(String accessToken, String? refreshToken)> signIn() async {
    String device = 'web';

    if (!kIsWeb) {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        device = 'desktop';
      } else if (Platform.isAndroid || Platform.isIOS) {
        device = 'mobile';
      }
    }

    final response = await FlutterWebAuth2.authenticate(
      url: '${AppConfig.googleauthurl}?device=$device',
      callbackUrlScheme: !kIsWeb ? AppConfig.callbackurlscheme : 'pc2e',
    );

    final redirectUri = Uri.parse(response);
    final tokens = SignInResponse.fromJson(redirectUri.queryParameters);

    return (tokens.accessToken, tokens.refreshToken);
  }
}
