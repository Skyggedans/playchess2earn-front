import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class SignInWithPasswordUseCase {
  const SignInWithPasswordUseCase({
    required this._signInRepository,
    required this._tokenRepository,
    required this._userRepository,
  });

  final SignInRepository _signInRepository;
  final TokenRepository _tokenRepository;
  final UserRepository _userRepository;

  Future<User> call(String userName, String password) async {
    try {
      final tokens = await _signInRepository.signIn(userName, password);

      await _tokenRepository.setAccessToken(tokens.$1);

      if (tokens.$2 != null) {
        await _tokenRepository.setRefreshToken(tokens.$2!);
      }

      return await _userRepository.getCurrent();
    } catch (_) {
      await _tokenRepository.clearAllTokens();

      rethrow;
    }
  }
}
