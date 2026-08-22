import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class SubmitBrandForReviewUseCase {
  const SubmitBrandForReviewUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call(String slug) => _repository.submitForReview(slug);
}
