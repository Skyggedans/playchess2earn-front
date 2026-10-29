import 'package:playchess2earn/src/features/recording/data/datasources/spectator_access_local_datasource.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/spectator_access_repository.dart';

class SpectatorAccessRepositoryImpl implements SpectatorAccessRepository {
  const SpectatorAccessRepositoryImpl({required this._localDataSource});

  final SpectatorAccessLocalDataSource _localDataSource;

  @override
  Future<bool?> read(String gameId) => _localDataSource.read(gameId);

  @override
  Future<void> write(String gameId, {required bool isVisible}) =>
      _localDataSource.write(gameId, isVisible: isVisible);
}
