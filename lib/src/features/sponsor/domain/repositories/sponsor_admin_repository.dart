import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// What the platform reviewers do with sponsorship. Kept apart from
/// [SponsorRepository]: it is a different audience, and nothing a brand or a
/// player sees should be able to call it by accident.
abstract class SponsorAdminRepository {
  /// Brands waiting for review, oldest submission first.
  Future<List<SponsorPendingBrand>> pendingBrands();

  Future<void> verifyBrand(String slug);

  /// [reason] goes to the audit log; the brand is not shown it.
  Future<void> rejectBrand(String slug, {String? reason});

  /// Quizzes waiting for review, with their answer keys.
  Future<List<SponsorQuiz>> pendingQuizzes();

  Future<void> approveQuiz(int missionId);

  /// [note] is what the brand reads when it opens the quiz again.
  Future<void> rejectQuiz(int missionId, {String? note});
}
