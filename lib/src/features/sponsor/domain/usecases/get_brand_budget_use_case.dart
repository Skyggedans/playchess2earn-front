import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandBudgetUseCase {
  const GetBrandBudgetUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<BrandBudget> call(String slug) => _repository.budget(slug);
}
