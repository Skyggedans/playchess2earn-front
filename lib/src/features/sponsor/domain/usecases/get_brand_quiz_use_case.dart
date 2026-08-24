import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandQuizUseCase {
  const GetBrandQuizUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorQuiz> call(String slug, int missionId) =>
      _repository.brandQuiz(slug, missionId);
}
