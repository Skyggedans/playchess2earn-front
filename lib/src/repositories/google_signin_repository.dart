import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_webview_auth/desktop_webview_auth.dart';
import 'package:desktop_webview_auth/google.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/models/models.dart';

class GoogleSignInRepository {
  GoogleSignInRepository(this.ref);

  final Ref ref;

  Future<(String accessToken, String? refreshToken)> signIn() async {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      final result = await DesktopWebviewAuth.signIn(
        GoogleSignInArgs(
          clientId: AppConfig.googleclientidweb,
          redirectUri: AppConfig.googleauthredirecturi,
          scope: 'profile',
        ),
      );

      if (result == null || result.accessToken == null) {
        throw Exception('No authentication or accessToken');
      }

      return (result.accessToken!, null);
    } else {
      final response = await FlutterWebAuth2.authenticate(
          url: AppConfig.googleauthredirecturi, callbackUrlScheme: 'pc2e');

      final tokens = SignInResponse.fromJson(jsonDecode(response));

      return (tokens.accessToken, tokens.refreshToken);
    }
  }
}
