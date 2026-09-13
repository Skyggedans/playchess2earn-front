import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetSponsorPlacementsUseCase {
  const GetSponsorPlacementsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorPlacement>> call() => _repository.placements();
}
