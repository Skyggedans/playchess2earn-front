import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Counts one copy of a brand's promo code — the "Perk copies" on its
/// dashboard.
///
/// Best effort, like [RecordSponsorPageOpenUseCase]: the code is on the
/// clipboard before the server hears of it, and stays there if it never does.
class RecordSponsorPerkCopyUseCase {
  const RecordSponsorPerkCopyUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<void> call(String slug) async {
    try {
      await _repository.recordPerkCopy(slug);
    } catch (_) {
      // Best effort: the code is copied either way.
    }
  }
}
