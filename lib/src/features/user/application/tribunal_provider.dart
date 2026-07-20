import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/tribunal_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/become_moderator_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/cast_vote_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_archived_case_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_moderator_status_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_open_case_count_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_open_cases_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_verdict_archive_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tribunal_provider.g.dart';

/// The tribunal endpoints are public reads with per-viewer flags; the authorized
/// Dio sends the JWT when signed in (so a moderator sees `canReview`) and nothing
/// when anonymous (the GETs still succeed).
@riverpod
TribunalRepository tribunalRepository(Ref ref) => TribunalRepositoryImpl(
  api: TribunalApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetOpenCasesUseCase getOpenCasesUseCase(Ref ref) =>
    GetOpenCasesUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetVerdictArchiveUseCase getVerdictArchiveUseCase(Ref ref) =>
    GetVerdictArchiveUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetArchivedCaseUseCase getArchivedCaseUseCase(Ref ref) =>
    GetArchivedCaseUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetOpenCaseCountUseCase getOpenCaseCountUseCase(Ref ref) =>
    GetOpenCaseCountUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetModeratorStatusUseCase getModeratorStatusUseCase(Ref ref) =>
    GetModeratorStatusUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
CastVoteUseCase castVoteUseCase(Ref ref) =>
    CastVoteUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
BecomeModeratorUseCase becomeModeratorUseCase(Ref ref) =>
    BecomeModeratorUseCase(repository: ref.read(tribunalRepositoryProvider));

/// Open cases awaiting review.
@riverpod
Future<List<TribunalCase>> openCases(Ref ref) =>
    ref.read(getOpenCasesUseCaseProvider).call();

/// The public verdict archive (resolved cases with full panels).
@riverpod
Future<List<TribunalResolvedCase>> verdictArchive(Ref ref) =>
    ref.read(getVerdictArchiveUseCaseProvider).call();

/// One resolved case — the lockout screen reads the case its lock points at.
@riverpod
Future<TribunalResolvedCase> archivedCase(Ref ref, int caseId) =>
    ref.read(getArchivedCaseUseCaseProvider).call(caseId: caseId);

/// Open-case count — the profile tab badge.
@riverpod
Future<int> openCaseCount(Ref ref) =>
    ref.read(getOpenCaseCountUseCaseProvider).call();

/// The signed-in user's moderator status + eligibility (authenticated).
@riverpod
Future<TribunalModeratorStatus> moderatorStatus(Ref ref) =>
    ref.read(getModeratorStatusUseCaseProvider).call();

/// Tribunal mutations (cast vote / become moderator); each refreshes the
/// affected reads. keepAlive so the notifier outlives the fire-and-forget call
/// (see FriendActions).
@Riverpod(keepAlive: true)
class TribunalActions extends _$TribunalActions {
  @override
  void build() {}

  Future<void> castVote({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  }) async {
    await ref
        .read(castVoteUseCaseProvider)
        .call(caseId: caseId, choice: choice, rationale: rationale);

    _invalidate();
  }

  Future<void> becomeModerator() async {
    await ref.read(becomeModeratorUseCaseProvider).call();

    _invalidate();
  }

  void _invalidate() {
    ref.invalidate(openCasesProvider);
    ref.invalidate(openCaseCountProvider);
    ref.invalidate(moderatorStatusProvider);
  }
}
