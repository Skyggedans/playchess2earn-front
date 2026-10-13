import 'package:playchess2earn/src/features/game/data/datasources/game_layout_local_datasource.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_layout_repository.dart';

class GameLayoutRepositoryImpl implements GameLayoutRepository {
  const GameLayoutRepositoryImpl({required this._localDataSource});

  final GameLayoutLocalDataSource _localDataSource;

  @override
  Future<CompactGameLayout> read() => _localDataSource.read();

  @override
  Future<void> write(CompactGameLayout layout) =>
      _localDataSource.write(layout);
}
