import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class CancelLobbyGameUseCase {
  const CancelLobbyGameUseCase({required this._repository});

  final LobbyRepository _repository;

  Future<void> call({required String id}) => _repository.cancelGame(id);
}
