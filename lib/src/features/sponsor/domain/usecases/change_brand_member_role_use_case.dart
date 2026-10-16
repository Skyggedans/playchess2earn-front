import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class ChangeBrandMemberRoleUseCase {
  const ChangeBrandMemberRoleUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call(String slug, int userId, SponsorRole role) =>
      _repository.changeMemberRole(slug, userId, role);
}
