import 'package:playchess2earn/src/features/recording/domain/repositories/spectator_access_repository.dart';

class GetSpectatorAccessUseCase {
  const GetSpectatorAccessUseCase({required this._repository});

  final SpectatorAccessRepository _repository;

  Future<bool?> call(String gameId) => _repository.read(gameId);
}
