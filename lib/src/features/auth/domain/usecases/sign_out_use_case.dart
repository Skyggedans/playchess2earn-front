import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SignOutUseCase {
  const SignOutUseCase({required TokenRepository tokenRepository})
    : _tokenRepository = tokenRepository;

  final TokenRepository _tokenRepository;

  Future<void> call() => _tokenRepository.clearAllTokens();
}
