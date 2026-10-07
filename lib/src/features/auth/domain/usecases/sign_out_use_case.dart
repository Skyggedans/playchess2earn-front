import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SignOutUseCase {
  const SignOutUseCase({
    required this._signInRepository,
    required this._tokenRepository,
  });

  final SignInRepository _signInRepository;
  final TokenRepository _tokenRepository;

  Future<void> call() => _tokenRepository.clearAllTokens();
}
