import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SetAccessTokenUseCase {
  const SetAccessTokenUseCase({required this._repository});

  final TokenRepository _repository;

  Future<void> call({required String token}) =>
      _repository.setAccessToken(token);
}
