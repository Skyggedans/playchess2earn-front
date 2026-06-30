import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SetRefreshTokenUseCase {
  const SetRefreshTokenUseCase({required this._repository});

  final TokenRepository _repository;

  Future<void> call({required String token}) =>
      _repository.setRefreshToken(token);
}
