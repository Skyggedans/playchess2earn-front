import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_auth/desktop_webview_auth.dart';
import 'package:desktop_webview_auth/google.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'services.dart';

class GoogleSignInService implements SignInService {
  GoogleSignInService()
      : googleSignIn = GoogleSignIn(
          clientId: kIsWeb
              ? '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com'
              : '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
          scopes: scopes,
        ),
        _tokenStreamController = StreamController() {
    final userChanges = googleSignIn.onCurrentUserChanged;

    userChanges.listen((account) async {
      final authentication = await account?.authentication;

      _tokenStreamController.sink.add(authentication?.accessToken);
    });
  }

  static const List<String> scopes = <String>[
    'https://www.googleapis.com/auth/userinfo.email',
    'https://www.googleapis.com/auth/userinfo.profile',
  ];

  final GoogleSignIn googleSignIn;

  final StreamController<String?> _tokenStreamController;

  @override
  get accessTokenChanges => _tokenStreamController.stream;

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
      final account = await googleSignIn.signIn();
      final authentication = await account?.authentication;

      _tokenStreamController.sink.add(authentication?.accessToken);
    }
  }

  @override
  Future<void> signOut() async {
    googleSignIn.signOut();
    _tokenStreamController.sink.add(null);
  }
}
