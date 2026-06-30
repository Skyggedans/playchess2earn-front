import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class ClearAllTokensUseCase {
  const ClearAllTokensUseCase({required this._repository});

  final TokenRepository _repository;

  Future<void> call() => _repository.clearAllTokens();
}
