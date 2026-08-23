import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_tweaks_repository.dart';

class SaveWatchTweaksUseCase {
  const SaveWatchTweaksUseCase({required this._repository});

  final WatchTweaksRepository _repository;

  Future<void> call(WatchTweaks tweaks) => _repository.write(tweaks);
}
