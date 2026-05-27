import 'package:playchess2earn/src/features/recording/data/datasources/recording_remote_datasource.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';

class RecordingRepositoryImpl implements RecordingRepository {
  const RecordingRepositoryImpl({
    required RecordingRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  final RecordingRemoteDataSource _remoteDataSource;

  @override
  Future<String> getRoomToken(String gameId) {
    return _remoteDataSource.getRoomToken(gameId);
  }
}
