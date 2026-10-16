import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_admin_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

/// The reviewers' calls, all on the authorized client. A write returns nothing:
/// the page re-reads its queue, so what the server answers with is not shown.
class SponsorAdminRepositoryImpl implements SponsorAdminRepository {
  const SponsorAdminRepositoryImpl({required this._api});

  final SponsorAdminApi _api;

  @override
  Future<List<SponsorPendingBrand>> pendingBrands() async =>
      (await _api.pendingBrands())
          .map(sponsorPendingBrandModelToEntity)
          .toList();

  @override
  Future<void> verifyBrand(String slug) async {
    await _api.verifyBrand(slug: slug);
  }

  @override
  Future<void> rejectBrand(String slug, {String? reason}) async {
    await _api.rejectBrand(
      slug: slug,
      request: BrandRejectRequest(reason: reason),
    );
  }

  @override
  Future<List<SponsorQuiz>> pendingQuizzes() async =>
      (await _api.pendingQuizzes()).map(sponsorQuizModelToEntity).toList();

  @override
  Future<void> approveQuiz(int missionId) async {
    await _api.approveQuiz(missionId: missionId);
  }

  @override
  Future<void> rejectQuiz(int missionId, {String? note}) async {
    await _api.rejectQuiz(
      missionId: missionId,
      request: QuizRejectRequest(note: note),
    );
  }
}
