import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetMyBrandsUseCase {
  const GetMyBrandsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<BrandSummary>> call() => _repository.myBrands();
}
