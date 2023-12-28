import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_auth/desktop_webview_auth.dart';
import 'package:desktop_webview_auth/google.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/services/services.dart';

class GoogleSignInService with TokenManager implements SignInService {
  GoogleSignInService(this.ref)
      : _googleSignIn = GoogleSignIn(
          clientId:
              kIsWeb ? AppConfig.googleclientidweb : AppConfig.googleclientid,
          scopes: scopes,
        ) {
    final userChanges = _googleSignIn.onCurrentUserChanged;

    userChanges.listen(_onUserChanges);
  }

  static const List<String> scopes = <String>[
    'https://www.googleapis.com/auth/userinfo.email',
    'https://www.googleapis.com/auth/userinfo.profile',
  ];

  @override
  final Ref ref;

  final GoogleSignIn _googleSignIn;
  final _log = Logger('GoogleSignInService');

  @override
  Future<bool> get isSignedIn => Future.value(true);

  @override
  Future<void> signIn() async {
    try {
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

        await persistTokens(
          AuthTokens(
            accessToken: result.accessToken!,
          ),
        );
      } else {
        final account = await _googleSignIn.signIn();
        final authentication = await account?.authentication;

        if (authentication == null || authentication.accessToken == null) {
          throw Exception('No authentication or accessToken');
        }

        await persistTokens(
          AuthTokens(
            accessToken: authentication.accessToken!,
          ),
        );
      }
    } catch (error) {
      _log.warning('Unable to sign in to Google: $error');
      await clearTokens();

      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await clearTokens();
  }

  // Future<AuthUser?> _getAuthUserFromToken(String? accessToken) async {
  //   if (accessToken == null) {
  //     return null;
  //   }

  //   final credentials = AccessCredentials(
  //     AccessToken(
  //       'Bearer',
  //       accessToken,
  //       DateTime.now().toUtc().add(const Duration(days: 365)),
  //     ),
  //     null,
  //     [],
  //   );

  //   final httpClient = authenticatedClient(Client(), credentials);
  //   final peopleApi = PeopleServiceApi(httpClient);

  //   final person = await peopleApi.people.get(
  //     'people/me',
  //     personFields: 'emailAddresses,names,nicknames,photos',
  //   );

  //   return AuthUser.fromGoogleApisPerson(person, accessToken);
  // }

  Future<void> _onUserChanges(GoogleSignInAccount? account) async {
    final authentication = await account?.authentication;

    // await persistTokens(
    //   AuthTokens(
    //     accessToken: authentication?.accessToken,
    //   ),
    // );
  }
}
