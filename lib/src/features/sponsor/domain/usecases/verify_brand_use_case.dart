import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class VerifyBrandUseCase {
  const VerifyBrandUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<void> call(String slug) => _repository.verifyBrand(slug);
}
