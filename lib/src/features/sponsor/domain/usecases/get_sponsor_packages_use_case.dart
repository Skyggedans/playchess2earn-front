import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetSponsorPackagesUseCase {
  const GetSponsorPackagesUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorPackage>> call() => _repository.packages();
}
