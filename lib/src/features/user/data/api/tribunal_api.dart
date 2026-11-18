import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/data/models/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:retrofit/retrofit.dart';

part 'tribunal_api.g.dart';

@RestApi()
abstract class TribunalApi {
  factory TribunalApi(Dio dio, {String baseUrl}) = _TribunalApi;

  @GET('/tribunal/cases')
  Future<List<TribunalCaseModel>> getOpenCases({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/archive/{caseId}')
  Future<TribunalResolvedCaseModel> getArchivedCase({
    @Path() required int caseId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// One page of the archive (EG-657).
  ///
  /// Every parameter is optional, and a request with none of them answers the
  /// newest page — which is what a client that predates the window sent.
  @GET('/tribunal/archive')
  Future<TribunalArchivePageModel> getArchive({
    @Query('from') int? from,
    @Query('after') String? after,
    @Query('size') int? size,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/count')
  Future<int> getOpenCaseCount({@CancelRequest() CancelToken? cancelToken});

  @GET('/tribunal/moderator/me')
  Future<TribunalModeratorStatusModel> getModeratorStatus({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The detector's working behind a case.
  ///
  /// MODERATOR-only, and while the case is OPEN, only a reviewer actually on
  /// its panel — the server 403s anyone else, and 404s when the accused has no
  /// fair-play reports at all. The client asks only when both gates already
  /// hold, so a 403 here means the two disagree.
  @GET('/tribunal/cases/{caseId}/dossier')
  Future<FairPlayDossierModel> getCaseDossier({
    @Path() required int caseId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/cases/{caseId}/vote')
  Future<void> castVote({
    @Path() required int caseId,
    @Body() required CastVoteRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The appeal window on one case. Authenticated, and the server 403s anyone
  /// but the accused — nobody else may learn whether a case was appealed.
  @GET('/tribunal/cases/{caseId}/appeal')
  Future<AppealStateModel> getAppealState({
    @Path() required int caseId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// File the appeal. Returns the same state the GET does, so the caller lands
  /// straight on the in-review view without a second round trip.
  @POST('/tribunal/cases/{caseId}/appeal')
  Future<AppealStateModel> submitAppeal({
    @Path() required int caseId,
    @Body() required AppealRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The caller's own most recent appeal, whichever case it was against, or
  /// null (204) if they have never filed one.
  ///
  /// The counterpart to [getAppealState], which needs a case id the client can
  /// only read off a standing lock. Winning an appeal LIFTS that lock, so
  /// without this the decision would become unreadable at the exact moment it
  /// took effect — and that is when the e-mail announcing it arrives.
  @GET('/tribunal/appeal/me')
  Future<AppealStateModel?> getMyAppeal({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The files attached to an appeal, keyed by the APPEAL's own case id.
  /// The appellant (or an admin) only — the server 403s everyone else.
  @GET('/tribunal/appeals/{appealCaseId}/attachments')
  Future<AppealAttachmentsModel> getAppealAttachments({
    @Path() required int appealCaseId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// One file onto the caller's open appeal. One per request, so each fits
  /// under the API's body cap and reports its own progress.
  @POST('/tribunal/appeals/{appealCaseId}/attachments')
  @MultiPart()
  Future<AppealAttachmentModel> uploadAppealAttachment({
    @Path() required int appealCaseId,
    @Part(name: 'file') required MultipartFile file,
    @SendProgress() ProgressCallback? onSendProgress,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Where the caller stands on the calibration test, or null (204) if they
  /// have never sat it — the same shape as [getMyAppeal].
  @GET('/tribunal/calibration')
  Future<CalibrationStateModel?> getCalibrationState({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Start a sitting, or resume the one already in flight.
  @POST('/tribunal/calibration')
  Future<CalibrationSessionModel> startCalibration({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/calibration/{sessionId}')
  Future<CalibrationResultModel> submitCalibration({
    @Path() required int sessionId,
    @Body() required SubmitCalibrationRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/bond')
  Future<ModeratorBondModel> getBond({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/bond')
  Future<ModeratorBondModel> postBond({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Retire: drop the role and settle the bond.
  @DELETE('/tribunal/bond')
  Future<ModeratorBondModel> retireAsModerator({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/moderator')
  Future<TribunalModeratorStatusModel> becomeModerator({
    @CancelRequest() CancelToken? cancelToken,
  });
}
