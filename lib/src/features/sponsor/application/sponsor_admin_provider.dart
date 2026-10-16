import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_admin_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_admin_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/approve_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_pending_brands_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/get_pending_quizzes_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/reject_brand_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/reject_quiz_use_case.dart';
import 'package:playchess2earn/src/features/sponsor/domain/usecases/verify_brand_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sponsor_admin_provider.g.dart';

/// Authorized only: there is nothing here a signed-out visitor could be shown.
@riverpod
SponsorAdminRepository sponsorAdminRepository(Ref ref) =>
    SponsorAdminRepositoryImpl(
      api: SponsorAdminApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
GetPendingBrandsUseCase getPendingBrandsUseCase(Ref ref) =>
    GetPendingBrandsUseCase(
      repository: ref.read(sponsorAdminRepositoryProvider),
    );

@riverpod
VerifyBrandUseCase verifyBrandUseCase(Ref ref) =>
    VerifyBrandUseCase(repository: ref.read(sponsorAdminRepositoryProvider));

@riverpod
RejectBrandUseCase rejectBrandUseCase(Ref ref) =>
    RejectBrandUseCase(repository: ref.read(sponsorAdminRepositoryProvider));

@riverpod
GetPendingQuizzesUseCase getPendingQuizzesUseCase(Ref ref) =>
    GetPendingQuizzesUseCase(
      repository: ref.read(sponsorAdminRepositoryProvider),
    );

@riverpod
ApproveQuizUseCase approveQuizUseCase(Ref ref) =>
    ApproveQuizUseCase(repository: ref.read(sponsorAdminRepositoryProvider));

@riverpod
RejectQuizUseCase rejectQuizUseCase(Ref ref) =>
    RejectQuizUseCase(repository: ref.read(sponsorAdminRepositoryProvider));

/// Brands waiting for review. Invalidated by every verify and reject, so the
/// row that was acted on leaves the list by the server's word, not the client's.
@riverpod
Future<List<SponsorPendingBrand>> pendingBrands(Ref ref) =>
    ref.read(getPendingBrandsUseCaseProvider)();

/// Quizzes waiting for review.
@riverpod
Future<List<SponsorQuiz>> pendingQuizzes(Ref ref) =>
    ref.read(getPendingQuizzesUseCaseProvider)();
