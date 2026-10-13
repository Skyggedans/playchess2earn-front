import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_layout_repository.dart';

class GetGameLayoutUseCase {
  const GetGameLayoutUseCase({required this._repository});

  final GameLayoutRepository _repository;

  Future<CompactGameLayout> call() => _repository.read();
}
