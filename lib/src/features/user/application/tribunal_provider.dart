import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/pickers/platform_appeal_evidence_picker.dart';
import 'package:playchess2earn/src/features/user/data/repositories/tribunal_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/become_moderator_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/cast_vote_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_appeal_attachments_use_case.dart';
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
import 'package:playchess2earn/src/features/user/domain/usecases/upload_appeal_attachment_use_case.dart';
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
GetAppealAttachmentsUseCase getAppealAttachmentsUseCase(Ref ref) =>
    GetAppealAttachmentsUseCase(
      repository: ref.watch(tribunalRepositoryProvider),
    );

@riverpod
UploadAppealAttachmentUseCase uploadAppealAttachmentUseCase(Ref ref) =>
    UploadAppealAttachmentUseCase(
      repository: ref.watch(tribunalRepositoryProvider),
    );

/// The file dialog the appeal form opens; a test hands it a fake.
@riverpod
AppealEvidencePicker appealEvidencePicker(Ref ref) =>
    const PlatformAppealEvidencePicker();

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
///
/// The cursor lives in the state rather than in a field on this notifier: it
/// is autoDispose, and a field would be gone the moment nothing was listening
/// — the same reason a notifier tear-off is never captured at build time.
@riverpod
class VerdictArchive extends _$VerdictArchive {
  @override
  Future<TribunalArchivePage> build() => ref
      .watch(getVerdictArchiveUseCaseProvider)
      .call(from: DateTime.now().subtract(archiveWindow));

  /// Appends the next page, or does nothing when there is none.
  Future<void> loadMore() async {
    final current = state.value;
    final cursor = current?.nextCursor;

    if (current == null || cursor == null) return;

    final next = await ref
        .read(getVerdictArchiveUseCaseProvider)
        .call(from: DateTime.now().subtract(archiveWindow), after: cursor);

    state = AsyncData(next.copyWith(items: [...current.items, ...next.items]));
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

/// The files attached to one appeal, keyed by the APPEAL's own case id.
///
/// The appellant's own: the server 403s anybody else, and this is only ever
/// watched from the appellant's appeal screen.
@riverpod
Future<AppealAttachments> appealAttachments(Ref ref, int appealCaseId) => ref
    .watch(getAppealAttachmentsUseCaseProvider)
    .call(appealCaseId: appealCaseId);

/// The names of the files that did not make it up with the appeal they were
/// filed with, per appeal.
///
/// Kept apart from the form, because the form is gone by the time anybody
/// could read it: filing the appeal swaps it for the review screen, and that
/// screen is where the player is told and can add the files again.
@Riverpod(keepAlive: true)
class AppealUploadFailures extends _$AppealUploadFailures {
  @override
  List<String> build(int appealCaseId) => const [];

  void record(List<String> names) => state = names;

  void clear() => state = const [];
}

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
  ///
  /// Then sends [evidence] onto the filed appeal one file at a time, telling
  /// [onProgress] which file it is on and how much of it has gone. The appeal
  /// is read again only after the last file, so the form — and its progress —
  /// stays on screen until everything has been sent. A file that fails does
  /// not stop the others; its name is kept in [appealUploadFailuresProvider]
  /// for the review screen to say so.
  Future<void> submitAppeal({
    required int caseId,
    required String statement,
    List<AppealEvidenceFile> evidence = const [],
    void Function(int index, double sent)? onProgress,
  }) async {
    final filed = await ref
        .read(submitAppealUseCaseProvider)
        .call(caseId: caseId, statement: statement);

    final appealCaseId = filed.appealCaseId;

    if (appealCaseId != null && evidence.isNotEmpty) {
      final failed = <String>[];

      for (final (index, file) in evidence.indexed) {
        // In order, one at a time: a sixth parallel upload would race the
        // server's five-file count, and the progress reads file by file.
        try {
          await ref
              .read(uploadAppealAttachmentUseCaseProvider)
              .call(
                appealCaseId: appealCaseId,
                file: file,
                onProgress: (sent) => onProgress?.call(index, sent),
              );
        } on Object {
          failed.add(file.name);
        }
      }

      ref
          .read(appealUploadFailuresProvider(appealCaseId).notifier)
          .record(failed);
      ref.invalidate(appealAttachmentsProvider(appealCaseId));
    }

    ref.invalidate(appealStateProvider(caseId));
  }

  /// Adds one more file to an appeal already filed and still open, then
  /// re-reads its list. Rethrows, so the review screen can mark the file.
  Future<void> addAppealEvidence({
    required int appealCaseId,
    required AppealEvidenceFile file,
    void Function(double sent)? onProgress,
  }) async {
    await ref
        .read(uploadAppealAttachmentUseCaseProvider)
        .call(appealCaseId: appealCaseId, file: file, onProgress: onProgress);

    ref.read(appealUploadFailuresProvider(appealCaseId).notifier).clear();
    ref.invalidate(appealAttachmentsProvider(appealCaseId));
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
