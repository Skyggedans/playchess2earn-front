import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/trophy_repository.dart';

class GetTrophiesUseCase {
  const GetTrophiesUseCase({required this._repository});

  final TrophyRepository _repository;

  Future<List<Trophy>> call({required int userId}) =>
      _repository.getTrophies(userId);
}
