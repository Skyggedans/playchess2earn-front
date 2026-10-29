import 'package:playchess2earn/src/features/recording/domain/repositories/spectator_access_repository.dart';

class SaveSpectatorAccessUseCase {
  const SaveSpectatorAccessUseCase({required this._repository});

  final SpectatorAccessRepository _repository;

  Future<void> call(String gameId, {required bool isVisible}) =>
      _repository.write(gameId, isVisible: isVisible);
}
