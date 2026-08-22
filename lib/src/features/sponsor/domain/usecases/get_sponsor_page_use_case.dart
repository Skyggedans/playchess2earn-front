import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetSponsorPageUseCase {
  const GetSponsorPageUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorProfile> call(String slug) => _repository.page(slug);
}
