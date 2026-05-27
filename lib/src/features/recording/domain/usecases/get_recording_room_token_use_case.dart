import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';

class GetRecordingRoomTokenUseCase {
  const GetRecordingRoomTokenUseCase({
    required RecordingRepository recordingRepository,
  }) : _repository = recordingRepository;

  final RecordingRepository _repository;

  Future<String> call(String gameId) => _repository.getRoomToken(gameId);
}
