import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandDashboardUseCase {
  const GetBrandDashboardUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<BrandDashboard> call(String slug) => _repository.dashboard(slug);
}
