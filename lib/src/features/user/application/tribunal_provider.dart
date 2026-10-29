import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/tribunal_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/become_moderator_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/cast_vote_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_appeal_state_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_archived_case_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_calibration_state_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_case_dossier_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_moderator_status_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_my_appeal_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_open_case_count_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_open_cases_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_verdict_archive_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/post_bond_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/retire_as_moderator_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/start_calibration_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/submit_appeal_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/submit_calibration_use_case.dart';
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

@riverpod
GetAppealStateUseCase getAppealStateUseCase(Ref ref) =>
    GetAppealStateUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetMyAppealUseCase getMyAppealUseCase(Ref ref) =>
    GetMyAppealUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
SubmitAppealUseCase submitAppealUseCase(Ref ref) =>
    SubmitAppealUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetCaseDossierUseCase getCaseDossierUseCase(Ref ref) =>
    GetCaseDossierUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
GetCalibrationStateUseCase getCalibrationStateUseCase(Ref ref) =>
    GetCalibrationStateUseCase(
      repository: ref.read(tribunalRepositoryProvider),
    );

@riverpod
StartCalibrationUseCase startCalibrationUseCase(Ref ref) =>
    StartCalibrationUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
SubmitCalibrationUseCase submitCalibrationUseCase(Ref ref) =>
    SubmitCalibrationUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
PostBondUseCase postBondUseCase(Ref ref) =>
    PostBondUseCase(repository: ref.read(tribunalRepositoryProvider));

@riverpod
RetireAsModeratorUseCase retireAsModeratorUseCase(Ref ref) =>
    RetireAsModeratorUseCase(repository: ref.read(tribunalRepositoryProvider));

/// The detector's working behind one case.
///
/// Read only when the panel gate already holds — see `_DossierPanel`. Kept out
/// of the case card's own build so a moderator scrolling ten open cases fires
/// zero requests instead of ten.
@riverpod
Future<FairPlayDossier> caseDossier(Ref ref, int caseId) =>
    ref.read(getCaseDossierUseCaseProvider).call(caseId: caseId);

/// Open cases awaiting review.
@riverpod
Future<List<TribunalCase>> openCases(Ref ref) =>
    ref.read(getOpenCasesUseCaseProvider).call();

/// How far back the archive looks — the window its own caption promises.
const archiveWindow = Duration(days: 30);

/// The public verdict archive (resolved cases with full panels), a page at a
/// time (EG-657).
///
/// The panel has always been captioned "Last 30 days" and the read had no
/// window and no page at all: it selected the whole table and the client drew
/// every row of it. Now it asks for that window and appends a page at a time,
/// by the cursor the server issues — not a page number, because a case
/// resolved between two reads would shift an offset window under the reader.
@riverpod
class VerdictArchive extends _$VerdictArchive {
  String? _nextCursor;
  var _hasMore = false;

  /// Whether there is another page to ask for.
  bool get hasMore => _hasMore;

  @override
  Future<List<TribunalResolvedCase>> build() async {
    final page = await ref
        .watch(getVerdictArchiveUseCaseProvider)
        .call(from: DateTime.now().subtract(archiveWindow));

    _nextCursor = page.nextCursor;
    _hasMore = page.hasMore;

    return page.items;
  }

  /// Appends the next page, or does nothing when there is none.
  Future<void> loadMore() async {
    final cursor = _nextCursor;

    if (cursor == null) return;

    final current = state.value ?? const <TribunalResolvedCase>[];

    final page = await ref
        .read(getVerdictArchiveUseCaseProvider)
        .call(from: DateTime.now().subtract(archiveWindow), after: cursor);

    _nextCursor = page.nextCursor;
    _hasMore = page.hasMore;

    state = AsyncData([...current, ...page.items]);
  }
}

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

/// The appeal window on one case — the appeal screen's whole state, and what
/// the lockout page reads to decide which call to action to draw.
///
/// Authenticated and accused-only: the server 403s anyone else, so this is
/// never watched for a case that isn't the viewer's own.
@riverpod
Future<AppealState> appealState(Ref ref, int caseId) =>
    ref.read(getAppealStateUseCaseProvider).call(caseId: caseId);

/// The viewer's own most recent appeal, whichever case it was against.
///
/// Only reached when there is no standing lock to read a case id from — which
/// is precisely the state a successful appeal leaves the player in.
@riverpod
Future<AppealState?> myAppeal(Ref ref) =>
    ref.read(getMyAppealUseCaseProvider).call();

/// Tribunal mutations (cast vote / become moderator / file an appeal); each
/// refreshes the affected reads. keepAlive so the notifier outlives the
/// fire-and-forget call (see FriendActions).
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

  /// Starts a sitting, or resumes the one already in flight.
  ///
  /// Rethrows [CalibrationNoCasesException] — the screen has to tell "not yet"
  /// apart from "not you", and only the first is worth trying again later.
  Future<CalibrationSession> startCalibration() =>
      ref.read(startCalibrationUseCaseProvider).call();

  Future<CalibrationResult> submitCalibration({
    required int sessionId,
    required Map<int, VoteChoice> answers,
  }) async {
    final result = await ref
        .read(submitCalibrationUseCaseProvider)
        .call(sessionId: sessionId, answers: answers);

    _invalidate();

    return result;
  }

  Future<void> postBond() async {
    await ref.read(postBondUseCaseProvider).call();

    _invalidate();
  }

  Future<void> retireAsModerator() async {
    await ref.read(retireAsModeratorUseCaseProvider).call();

    _invalidate();
  }

  /// File the one appeal [caseId] gets.
  ///
  /// Rethrows whatever the repository raised — including
  /// `AppealNoReviewersException`, which the screen must tell apart from a
  /// rejection. The refreshed state carries the statement back, so the
  /// in-review view that replaces the form quotes what the server holds.
  Future<void> submitAppeal({
    required int caseId,
    required String statement,
  }) async {
    await ref
        .read(submitAppealUseCaseProvider)
        .call(caseId: caseId, statement: statement);

    ref.invalidate(appealStateProvider(caseId));
  }

  /// Re-reads the signed-in user once an appeal overturned the verdict, and
  /// waits for it.
  ///
  /// The server lifted the lock when the panel decided; the session here still
  /// carries it until it is read again, and the lock gate would put the
  /// lockout straight back up over the lobby.
  Future<void> reloadSession() async {
    refreshCurrentUser(ref);

    await ref.read(currentUserProvider.future);
  }

  /// The fresh panel has decided — the server's TRIBUNAL_APPEAL_DECIDED,
  /// arriving live.
  ///
  /// Every appeal read is stale at that moment: the screen still says "in
  /// review", and going to `/appeal` from `/appeal` re-reads nothing. An upheld
  /// appeal has also lifted the lock on the server, so the session is read
  /// again, or the lock gate would keep the lockout up until a reload.
  void onAppealDecided() {
    ref.invalidate(appealStateProvider);
    ref.invalidate(myAppealProvider);
    refreshCurrentUser(ref);
  }

  /// A case has been decided — the server's TRIBUNAL_VERDICT, arriving live.
  ///
  /// The decided case leaves the open list and joins the archive, so all three
  /// of the tab's reads are stale at once. Told in so many words that a
  /// verdict landed, the player would otherwise open yesterday's list over
  /// yesterday's badge.
  void onVerdictArrived() {
    ref.invalidate(openCasesProvider);
    ref.invalidate(openCaseCountProvider);
    ref.invalidate(verdictArchiveProvider);
  }

  /// A fresh case needs reviewers — the server's TRIBUNAL_CASE_OPENED.
  ///
  /// One more row and one more on the badge. The archive is not touched by a
  /// case that has only just opened, so it is not re-read.
  void onCaseOpened() {
    ref.invalidate(openCasesProvider);
    ref.invalidate(openCaseCountProvider);
  }

  void _invalidate() {
    ref.invalidate(openCasesProvider);
    ref.invalidate(openCaseCountProvider);
    ref.invalidate(moderatorStatusProvider);
  }
}
