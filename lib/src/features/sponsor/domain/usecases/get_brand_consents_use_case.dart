import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Who currently agrees to be named by one brand.
class GetBrandConsentsUseCase {
  const GetBrandConsentsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorConsent>> call(String slug) =>
      _repository.brandConsents(slug);
}
