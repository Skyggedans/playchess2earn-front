import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// The brand's upcoming events a campaign could take, each with the reason it
/// cannot when it cannot.
class GetAvailableEventsUseCase {
  const GetAvailableEventsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorAvailableEvent>> call(String slug, int campaignId) =>
      _repository.availableEvents(slug, campaignId);
}
