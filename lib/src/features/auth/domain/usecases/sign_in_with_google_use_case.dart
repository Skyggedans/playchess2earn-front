import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase({
    required this._googleSignInRepository,
    required this._tokenRepository,
    required this._userRepository,
  });

  final GoogleSignInRepository _googleSignInRepository;
  final TokenRepository _tokenRepository;
  final UserRepository _userRepository;

  Future<User> call() async {
    try {
      final tokens = await _googleSignInRepository.signIn();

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
