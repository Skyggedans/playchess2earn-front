import 'dart:async';

import 'package:playchess2earn/src/entities/entities.dart';

abstract interface class SignInService {
  Future<void> signIn();
  Future<void> signOut();
  Future<bool> get isSignedIn;
  Stream<String?> get accessTokenChanges;
  Stream<AuthUser?> get authUserChanges;
}
