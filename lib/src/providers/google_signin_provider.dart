import 'package:google_sign_in/google_sign_in.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'google_signin_provider.g.dart';

@riverpod
GoogleSignIn googleSignIn(GoogleSignInRef ref) {
  return GoogleSignIn(
    clientId:
        '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com',
    scopes: [
      'email',
    ],
  );
}
