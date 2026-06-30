import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';

class GetGameByIdUseCase {
  const GetGameByIdUseCase({required this._repository});

  final GameRepository _repository;

  Future<Game> call({required String gameId}) => _repository.getById(gameId);
}
