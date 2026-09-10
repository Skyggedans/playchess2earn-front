import 'package:playchess2earn/src/features/game/domain/entities/dispute.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/dispute_repository.dart';

class FileDisputeUseCase {
  const FileDisputeUseCase({required this._repository});

  final DisputeRepository _repository;

  Future<void> call({required String gameId, required String reason}) =>
      _repository.file(Dispute(gameId: gameId, reason: reason));
}
