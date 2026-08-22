import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetSponsorDirectoryUseCase {
  const GetSponsorDirectoryUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorListing>> call({int page = 0}) =>
      _repository.directory(page: page);
}
