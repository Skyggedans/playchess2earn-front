import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Sends one batch of the sponsor beacon — the impressions and clicks on a
/// brand's dashboard (EG-785).
///
/// Best effort, like [RecordSponsorPageOpenUseCase]: the count is the brand's
/// business, not the viewer's, so a refused or offline call never reaches the
/// screen that drew the placement.
class RecordSponsorBeaconsUseCase {
  const RecordSponsorBeaconsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<void> call(List<SponsorBeaconEvent> events) async {
    if (events.isEmpty) return;

    try {
      await _repository.recordBeacons(events);
    } catch (_) {
      // Best effort: the placement has drawn either way.
    }
  }
}
