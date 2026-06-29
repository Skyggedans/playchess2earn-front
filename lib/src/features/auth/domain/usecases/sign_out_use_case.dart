import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SignOutUseCase {
  const SignOutUseCase({required this._tokenRepository});

  final TokenRepository _tokenRepository;

  Future<void> call() => _tokenRepository.clearAllTokens();
}
