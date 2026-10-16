import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

/// The reviewers' queue, with the server's one habit that matters here: acting
/// on a row takes it out of the next read, so a page that re-reads after an
/// action shows the row gone only if the action really went through.
class FakeSponsorAdminRepository implements SponsorAdminRepository {
  List<SponsorPendingBrand> brands = const [];
  List<SponsorQuiz> quizzes = const [];

  int brandReads = 0;
  int quizReads = 0;

  /// Thrown by the next read, persistently until cleared: Riverpod retries a
  /// provider that threw, so a one-shot failure would end in data.
  Object? failBrandsWith;
  Object? failQuizzesWith;

  /// Thrown by the next write only, then cleared.
  Object? failWriteNext;

  final List<String> verified = [];
  final List<(String, String?)> rejectedBrands = [];
  final List<int> approved = [];
  final List<(int, String?)> rejectedQuizzes = [];

  @override
  Future<List<SponsorPendingBrand>> pendingBrands() async {
    brandReads++;

    final failure = failBrandsWith;

    if (failure != null) throw failure;

    return brands;
  }

  @override
  Future<List<SponsorQuiz>> pendingQuizzes() async {
    quizReads++;

    final failure = failQuizzesWith;

    if (failure != null) throw failure;

    return quizzes;
  }

  @override
  Future<void> verifyBrand(String slug) async {
    _maybeFailWrite();

    verified.add(slug);
    brands = brands.where((row) => row.slug != slug).toList();
  }

  @override
  Future<void> rejectBrand(String slug, {String? reason}) async {
    _maybeFailWrite();

    rejectedBrands.add((slug, reason));
    brands = brands.where((row) => row.slug != slug).toList();
  }

  @override
  Future<void> approveQuiz(int missionId) async {
    _maybeFailWrite();

    approved.add(missionId);
    quizzes = quizzes.where((row) => row.missionId != missionId).toList();
  }

  @override
  Future<void> rejectQuiz(int missionId, {String? note}) async {
    _maybeFailWrite();

    rejectedQuizzes.add((missionId, note));
    quizzes = quizzes.where((row) => row.missionId != missionId).toList();
  }

  void _maybeFailWrite() {
    final failure = failWriteNext;

    if (failure == null) return;

    failWriteNext = null;

    throw failure;
  }
}

SponsorPendingBrand pendingBrandFixture({
  String slug = 'skybet',
  String name = 'SKYBET',
  String categoryLabel = 'Betting',
  DateTime? submittedAt,
  int members = 2,
}) => SponsorPendingBrand(
  slug: slug,
  name: name,
  accent: '#c9d645',
  categoryLabel: categoryLabel,
  submittedAt: submittedAt ?? DateTime.utc(2026, 10, 12, 9),
  members: members,
);

SponsorQuiz pendingQuizFixture({
  int missionId = 31,
  String title = 'About Nordwing',
  String brandSlug = 'nordwing',
  String brandName = 'NORDWING',
}) => SponsorQuiz(
  missionId: missionId,
  status: .pendingReview,
  title: title,
  passScore: 1,
  brandSlug: brandSlug,
  brandName: brandName,
  questions: const [
    SponsorQuizQuestion(
      prompt: 'Where does it fly?',
      options: ['Nowhere', 'Scandinavia'],
      correctIndex: 1,
    ),
  ],
);
