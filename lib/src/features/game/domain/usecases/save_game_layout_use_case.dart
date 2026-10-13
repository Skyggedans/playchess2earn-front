import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_layout_repository.dart';

class SaveGameLayoutUseCase {
  const SaveGameLayoutUseCase({required this._repository});

  final GameLayoutRepository _repository;

  Future<void> call(CompactGameLayout layout) => _repository.write(layout);
}
