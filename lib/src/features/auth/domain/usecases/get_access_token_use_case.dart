import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class GetAccessTokenUseCase {
  const GetAccessTokenUseCase({required this._repository});

  final TokenRepository _repository;

  Future<String?> call() => _repository.accessToken;
}
