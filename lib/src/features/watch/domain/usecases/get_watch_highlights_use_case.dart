import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';

class GetWatchHighlightsUseCase {
  const GetWatchHighlightsUseCase({required this._repository});

  final WatchRepository _repository;

  Future<WatchHighlights> call() => _repository.getHighlights();
}
