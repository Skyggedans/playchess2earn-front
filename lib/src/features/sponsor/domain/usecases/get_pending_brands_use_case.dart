import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class GetPendingBrandsUseCase {
  const GetPendingBrandsUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<List<SponsorPendingBrand>> call() => _repository.pendingBrands();
}
