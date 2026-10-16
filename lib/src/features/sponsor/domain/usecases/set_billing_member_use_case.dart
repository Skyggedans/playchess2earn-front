import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class SetBillingMemberUseCase {
  const SetBillingMemberUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call(String slug, int userId) =>
      _repository.setBillingMember(slug, userId);
}
