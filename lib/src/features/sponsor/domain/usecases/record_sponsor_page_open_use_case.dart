import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Counts one open of a brand's page — the "Page opens" on its dashboard.
///
/// Best effort: the count is the brand's business, not the visitor's, so a
/// refused or offline call never reaches the page that made it.
class RecordSponsorPageOpenUseCase {
  const RecordSponsorPageOpenUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<void> call(String slug) async {
    try {
      await _repository.recordPageOpen(slug);
    } catch (_) {
      // Best effort: the page has drawn either way.
    }
  }
}
