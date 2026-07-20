import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/referral_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/referral_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/claim_referral_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_referral_history_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_referral_invites_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_referral_leaderboard_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_referral_preview_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_referral_summary_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/record_referral_visit_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/set_referral_privacy_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'referral_provider.g.dart';

/// Referral data is private to its owner, so the reads need the JWT. The two
/// public endpoints (`/referral/{code}` and its visit counter) go through the
/// same Dio: it simply sends no token when anonymous, which is exactly what the
/// `/join/{code}` landing needs before the visitor has signed in.
@riverpod
ReferralRepository referralRepository(Ref ref) => ReferralRepositoryImpl(
  api: ReferralApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetReferralSummaryUseCase getReferralSummaryUseCase(Ref ref) =>
    GetReferralSummaryUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
GetReferralInvitesUseCase getReferralInvitesUseCase(Ref ref) =>
    GetReferralInvitesUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
GetReferralHistoryUseCase getReferralHistoryUseCase(Ref ref) =>
    GetReferralHistoryUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
GetReferralLeaderboardUseCase getReferralLeaderboardUseCase(Ref ref) =>
    GetReferralLeaderboardUseCase(
      repository: ref.read(referralRepositoryProvider),
    );

@riverpod
SetReferralPrivacyUseCase setReferralPrivacyUseCase(Ref ref) =>
    SetReferralPrivacyUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
ClaimReferralUseCase claimReferralUseCase(Ref ref) =>
    ClaimReferralUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
GetReferralPreviewUseCase getReferralPreviewUseCase(Ref ref) =>
    GetReferralPreviewUseCase(repository: ref.read(referralRepositoryProvider));

@riverpod
RecordReferralVisitUseCase recordReferralVisitUseCase(Ref ref) =>
    RecordReferralVisitUseCase(
      repository: ref.read(referralRepositoryProvider),
    );

/// The signed-in user's invite, funnel and reward split.
@riverpod
Future<ReferralSummary> referralSummary(Ref ref) =>
    ref.read(getReferralSummaryUseCaseProvider).call();

/// People the signed-in user invited (newest first).
@riverpod
Future<List<ReferralInvite>> referralInvites(Ref ref) =>
    ref.read(getReferralInvitesUseCaseProvider).call();

/// The signed-in user's reward accrual log (newest first).
@riverpod
Future<List<ReferralHistoryEntry>> referralHistory(Ref ref) =>
    ref.read(getReferralHistoryUseCaseProvider).call();

/// This month's referrer ranking, as the signed-in user may see it.
@riverpod
Future<ReferralLeaderboard> referralLeaderboard(Ref ref) =>
    ref.read(getReferralLeaderboardUseCaseProvider).call();

/// Who owns a code — for the `/join/{code}` landing, before signing in.
@riverpod
Future<ReferralPreview> referralPreview(Ref ref, String code) =>
    ref.read(getReferralPreviewUseCaseProvider).call(code: code);

/// Referral mutations (privacy toggle, claim, visit); each refreshes the reads
/// it affects. keepAlive so the notifier outlives the fire-and-forget call.
@Riverpod(keepAlive: true)
class ReferralActions extends _$ReferralActions {
  @override
  void build() {}

  Future<void> setPrivacy(ReferralLeaderboardPrivacy privacy) async {
    await ref.read(setReferralPrivacyUseCaseProvider).call(privacy: privacy);

    _invalidate();
  }

  Future<void> claim(String code) async {
    await ref.read(claimReferralUseCaseProvider).call(code: code);

    _invalidate();
  }

  /// Fire-and-forget: a funnel counter is never worth failing a page load over.
  Future<void> recordVisit(String code) async {
    try {
      await ref.read(recordReferralVisitUseCaseProvider).call(code: code);
    } catch (_) {
      // Display-only metric — swallow.
    }
  }

  void _invalidate() {
    ref.invalidate(referralSummaryProvider);
    ref.invalidate(referralInvitesProvider);
    ref.invalidate(referralHistoryProvider);
    ref.invalidate(referralLeaderboardProvider);
  }
}
