import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Everything this player has agreed to, withdrawn or not.
class GetMyConsentsUseCase {
  const GetMyConsentsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorConsent>> call() => _repository.myConsents();
}
