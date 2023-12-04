import 'dart:async';

abstract interface class SignInService {
  Future<void> signIn();
  Future<void> signOut();
  Future<bool> get isSignedIn;
  Stream<String?> get accessTokenChanges;
}
