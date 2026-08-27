import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';

class ExportGamesPgnUseCase {
  const ExportGamesPgnUseCase({required this._repository});

  final ProfileGamesRepository _repository;

  Future<String> call({required List<String> gameIds}) =>
      _repository.exportPgn(gameIds);
}
