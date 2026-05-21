import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/user/presentation/controllers/user.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';
import 'package:playchess2earn/src/features/auth/data/services/token_manager.dart';

class PasswordSignInService with TokenManager {
  PasswordSignInService(this.ref);

  @override
  final Ref ref;

  Future<void> signIn(String userName, String password) async {
    try {
      final tokens = await _signInRepo.signIn(userName, password);

      await persistTokens(tokens.$1, refreshToken: tokens.$2);
    } catch (error) {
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

  SignInRepository get _signInRepo => ref.read(signInRepositoryProvider);

  UserRepository get _userRepo => ref.read(userRepositoryProvider);
}
