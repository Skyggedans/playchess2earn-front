import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class RejectBrandUseCase {
  const RejectBrandUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<void> call(String slug, {String? reason}) =>
      _repository.rejectBrand(slug, reason: reason);
}
