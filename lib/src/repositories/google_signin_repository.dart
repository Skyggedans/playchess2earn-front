import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/models/models.dart';

class GoogleSignInRepository {
  GoogleSignInRepository(this.ref);

  final Ref ref;

  Future<(String accessToken, String? refreshToken)> signIn() async {
    final response = await FlutterWebAuth2.authenticate(
      url: AppConfig.googleauthurl,
      callbackUrlScheme: AppConfig.callbackurlscheme,
    );

    final redirectUri = Uri.parse(response);
    final tokens = SignInResponse.fromJson(redirectUri.queryParameters);

    return (tokens.accessToken, tokens.refreshToken);
  }
}
