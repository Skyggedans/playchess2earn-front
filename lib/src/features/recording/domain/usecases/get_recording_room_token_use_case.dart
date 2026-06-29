import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';

class GetRecordingRoomTokenUseCase {
  const GetRecordingRoomTokenUseCase({required this._recordingRepository});

  final RecordingRepository _recordingRepository;

  Future<String> call(String gameId) =>
      _recordingRepository.getRoomToken(gameId);
}
