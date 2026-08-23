import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_tweaks_repository.dart';

class GetWatchTweaksUseCase {
  const GetWatchTweaksUseCase({required this._repository});

  final WatchTweaksRepository _repository;

  Future<WatchTweaks> call() => _repository.read();
}
