import 'package:playchess2earn/src/features/watch/data/datasources/watch_tweaks_local_datasource.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_tweaks_repository.dart';

class WatchTweaksRepositoryImpl implements WatchTweaksRepository {
  const WatchTweaksRepositoryImpl({required this._localDataSource});

  final WatchTweaksLocalDataSource _localDataSource;

  @override
  Future<WatchTweaks> read() => _localDataSource.read();

  @override
  Future<void> write(WatchTweaks tweaks) => _localDataSource.write(tweaks);
}
