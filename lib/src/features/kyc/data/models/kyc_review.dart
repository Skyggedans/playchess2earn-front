// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc.dart';

part 'kyc_review.freezed.dart';
part 'kyc_review.g.dart';

/// Mirrors the backend `KycVerificationStatus` — the stored lifecycle, which
/// only the admin queue reads.
enum KycVerificationModelStatus {
  DRAFT,
  PENDING,
  APPROVED,
  REJECTED,
  DUPLICATE_SUSPECTED,
}

/// Mirrors the backend `KycIdDocumentType`.
enum KycIdDocumentModelType {
  PASSPORT,
  ID_CARD,
  DRIVING_LICENCE,
  RESIDENCE_PERMIT,
}

/// Jackson names a Kotlin `isAvailable` either way depending on its version;
/// read both rather than bet on one.
Object? readKycDocumentAvailable(Map<dynamic, dynamic> json, String key) =>
    json['isAvailable'] ?? json['available'];

/// The back's `KycAdminDocumentDto`.
@Freezed(copyWith: false, equal: false)
abstract class KycReviewDocumentModel with _$KycReviewDocumentModel {
  const factory KycReviewDocumentModel({
    required KycDocumentModelKind kind,
    required KycDocumentModelStatus status,
    required String contentType,
    required int sizeBytes,
    int? uploadedAt,
    String? rejectionReason,
    String? fileName,
    @JsonKey(readValue: readKycDocumentAvailable)
    @Default(true)
    bool isAvailable,
  }) = _KycReviewDocumentModel;

  factory KycReviewDocumentModel.fromJson(Map<String, dynamic> json) =>
      _$KycReviewDocumentModelFromJson(json);
}

/// The back's `KycAdminDto`: one submission in `GET /admin/kyc`, and what a
/// decision answers.
@Freezed(copyWith: false, equal: false)
abstract class KycReviewModel with _$KycReviewModel {
  const factory KycReviewModel({
    required int id,
    required int userId,
    required String nickname,
    required String email,
    required KycVerificationModelStatus status,
    int? submittedAt,
    int? decidedAt,
    int? reviewedBy,
    String? decisionNote,
    @Default([]) List<KycReviewDocumentModel> documents,

    /// Set on a DUPLICATE_SUSPECTED row (EG-844).
    int? duplicateOfUserId,
  }) = _KycReviewModel;

  factory KycReviewModel.fromJson(Map<String, dynamic> json) =>
      _$KycReviewModelFromJson(json);
}

/// The body of `POST /admin/kyc/{id}/approve` (EG-844).
@Freezed(copyWith: false, equal: false)
abstract class KycApproveRequestModel with _$KycApproveRequestModel {
  const factory KycApproveRequestModel({
    required String country,
    required KycIdDocumentModelType documentType,
    required String documentNumber,
  }) = _KycApproveRequestModel;

  factory KycApproveRequestModel.fromJson(Map<String, dynamic> json) =>
      _$KycApproveRequestModelFromJson(json);
}

/// The body of `POST /admin/kyc/{id}/reject`. Absent reasons are left out.
@Freezed(copyWith: false, equal: false)
abstract class KycRejectRequestModel with _$KycRejectRequestModel {
  @JsonSerializable(includeIfNull: false)
  const factory KycRejectRequestModel({
    String? idDocumentReason,
    String? selfieReason,
    String? note,
  }) = _KycRejectRequestModel;

  factory KycRejectRequestModel.fromJson(Map<String, dynamic> json) =>
      _$KycRejectRequestModelFromJson(json);
}

/// The back's `KycDocumentUrlDto`: one short-lived link to a photograph.
@Freezed(copyWith: false, equal: false)
abstract class KycDocumentUrlModel with _$KycDocumentUrlModel {
  const factory KycDocumentUrlModel({
    required String url,
    required int expiresAt,
    required String contentType,
  }) = _KycDocumentUrlModel;

  factory KycDocumentUrlModel.fromJson(Map<String, dynamic> json) =>
      _$KycDocumentUrlModelFromJson(json);
}
