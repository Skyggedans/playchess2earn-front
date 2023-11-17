import 'package:google_sign_in/google_sign_in.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

part 'google_signin_provider.g.dart';

const List<String> scopes = <String>[
  'email',
  'profile',
];

@riverpod
GoogleSignIn googleSignIn(GoogleSignInRef ref) {
  return GoogleSignIn(
    clientId: kIsWeb
        ? '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com'
        : '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
    scopes: scopes,
  );
}

@riverpod
Future<bool> isSignedIn(IsSignedInRef ref) async {
  final googleSignIn = ref.watch(googleSignInProvider);

  return googleSignIn.isSignedIn();
}

@riverpod
Stream<GoogleSignInAccount?> currentUser(CurrentUserRef ref) async* {
  final googleSignIn = ref.watch(googleSignInProvider);

  yield googleSignIn.currentUser;

  final userChanges = googleSignIn.onCurrentUserChanged;

  await for (final account in userChanges) {
    bool isAuthorized = account != null;

    if (kIsWeb && account != null) {
      isAuthorized = await googleSignIn.canAccessScopes(scopes);
      print(isAuthorized);
    }

    yield account;
  }
}
