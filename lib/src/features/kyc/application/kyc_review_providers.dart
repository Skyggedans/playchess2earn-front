import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/kyc/data/api/kyc_review_api.dart';
import 'package:playchess2earn/src/features/kyc/data/repositories/kyc_review_repository_impl.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_review_repository.dart';
import 'package:playchess2earn/src/features/kyc/domain/usecases/kyc_review_use_cases.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kyc_review_providers.g.dart';

/// ADMIN only on the server, so always the authorized client.
@riverpod
KycReviewRepository kycReviewRepository(Ref ref) => KycReviewRepositoryImpl(
  api: KycReviewApi(
    ref.watch(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  ),
);

@riverpod
GetKycQueueUseCase getKycQueueUseCase(Ref ref) =>
    GetKycQueueUseCase(repository: ref.watch(kycReviewRepositoryProvider));

@riverpod
ApproveKycUseCase approveKycUseCase(Ref ref) =>
    ApproveKycUseCase(repository: ref.watch(kycReviewRepositoryProvider));

@riverpod
RejectKycUseCase rejectKycUseCase(Ref ref) =>
    RejectKycUseCase(repository: ref.watch(kycReviewRepositoryProvider));

@riverpod
GetKycDocumentUrlUseCase getKycDocumentUrlUseCase(Ref ref) =>
    GetKycDocumentUrlUseCase(
      repository: ref.watch(kycReviewRepositoryProvider),
    );

/// A refusal is the server's answer, not a hiccup; anything else is retried
/// a few times.
Duration? kycQueueRetry(int retryCount, Object error) {
  if (error is KycReviewException && error.isRefusal) return null;

  return retryCount >= 3 ? null : Duration(milliseconds: 400 << retryCount);
}

/// The submissions in [status], oldest first.
@Riverpod(retry: kycQueueRetry)
Future<List<KycReview>> kycQueue(Ref ref, KycVerificationStatus status) =>
    ref.watch(getKycQueueUseCaseProvider).call(status);
