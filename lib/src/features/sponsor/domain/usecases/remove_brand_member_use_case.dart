import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class RemoveBrandMemberUseCase {
  const RemoveBrandMemberUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<Brand> call(String slug, int userId) =>
      _repository.removeMember(slug, userId);
}
