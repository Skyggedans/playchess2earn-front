import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/services/services.dart';

class PasswordSignInService with TokenManager {
  PasswordSignInService(this.ref);

  @override
  final Ref ref;

  final _log = Logger('PasswordSignInService');

  Future<void> signIn(String userName, String password) async {
    try {
      final tokens = await _signInRepo.signIn(userName, password);

      await persistTokens(
        tokens.$1,
        refreshToken: tokens.$2,
      );
    } catch (error) {
      _log.warning('Unable to sign in: $error');
      await clearTokens();

      rethrow;
    }
  }

  Future<void> signUp(String userName, String email, String password) async {
    await _userRepo.create(
      email: email,
      nickname: userName,
      password: password,
    );
  }

  Future<void> signOut() async {
    clearTokens();
  }

  SignInRepository get _signInRepo => ref.read(signInRepositoryProvider);
  UserRepository get _userRepo => ref.read(userRepositoryProvider);
}
