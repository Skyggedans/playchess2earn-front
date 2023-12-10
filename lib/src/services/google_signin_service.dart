import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_auth/desktop_webview_auth.dart';
import 'package:desktop_webview_auth/google.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/people/v1.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart';
import 'package:playchess2earn/src/entities/entities.dart';

import 'services.dart';

class GoogleSignInService implements SignInService {
  GoogleSignInService()
      : _googleSignIn = GoogleSignIn(
          clientId: kIsWeb
              ? '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com'
              : '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
          scopes: scopes,
        ),
        _tokenStreamController = StreamController() {
    final userChanges = _googleSignIn.onCurrentUserChanged;

    userChanges.listen((account) async {
      final authentication = await account?.authentication;

      _tokenStreamController.sink.add(authentication?.accessToken);
    });
  }

  static const List<String> scopes = <String>[
    'https://www.googleapis.com/auth/userinfo.email',
    'https://www.googleapis.com/auth/userinfo.profile',
  ];

  final GoogleSignIn _googleSignIn;
  final StreamController<String?> _tokenStreamController;

  @override
  get accessTokenChanges => _tokenStreamController.stream;

  @override
  get authUserChanges => _tokenStreamController.stream
      .asyncMap((token) => _getAuthUserFromToken(token));

  // @override
  // Future<bool> get isSignedIn => accessTokenChanges
  //     .asBroadcastStream()
  //     .last
  //     .then((value) => value != null); //Future.value(true);

  @override
  Future<bool> get isSignedIn => Future.value(true);

  @override
  Future<void> signIn() async {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      final result = await DesktopWebviewAuth.signIn(
        GoogleSignInArgs(
          clientId:
              '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com',
          redirectUri: 'http://localhost:8080/oauth2/authorization/google',
          scope: 'profile',
        ),
      );

      _tokenStreamController.sink.add(result?.accessToken);
    } else {
      final account = await _googleSignIn.signIn();
      final authentication = await account?.authentication;

      _tokenStreamController.sink.add(authentication?.accessToken);
    }
  }

  @override
  Future<void> signOut() async {
    _googleSignIn.signOut();
    _tokenStreamController.sink.add(null);
  }

  Future<AuthUser?> _getAuthUserFromToken(String? accessToken) async {
    if (accessToken == null) {
      return null;
    }

    final credentials = AccessCredentials(
      AccessToken(
        'Bearer',
        accessToken,
        DateTime.now().toUtc().add(const Duration(days: 365)),
      ),
      null,
      [],
    );

    final httpClient = authenticatedClient(Client(), credentials);
    final peopleApi = PeopleServiceApi(httpClient);

    final person = await peopleApi.people.get(
      'people/me',
      personFields: 'emailAddresses,names,nicknames,photos',
    );

    final authUser = AuthUser.fromGoogleApisPerson(person);

    return authUser.copyWith(accessToken: accessToken);
  }
}
