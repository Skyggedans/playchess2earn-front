import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';

part 'kyc_review.freezed.dart';

/// Where one verification attempt stands, as the review queue stores it.
///
/// Not [KycStatus]: that is the player's own reading, which has no
/// [duplicateSuspected] — a held attempt reads as in review to its owner
/// (EG-844).
enum KycVerificationStatus {
  draft,
  pending,
  approved,
  rejected,

  /// Approved by a reviewer, but with a document another account was already
  /// verified with. Held until somebody rejects it; it cannot be approved.
  duplicateSuspected,
}

/// The kind of identity document a reviewer read the number off.
enum KycIdDocumentType { passport, idCard, drivingLicence, residencePermit }

/// One photograph of a submission, as a reviewer sees it. There is no link on
/// it: one is asked for when the reviewer opens the photograph.
@Freezed(fromJson: false, toJson: false)
abstract class KycReviewDocument with _$KycReviewDocument {
  const factory KycReviewDocument({
    required KycDocumentKind kind,
    required KycDocumentStatus status,
    required String contentType,
    required int sizeBytes,
    DateTime? uploadedAt,
    String? rejectionReason,
    String? fileName,

    /// False once the retention sweep has taken the file.
    @Default(true) bool isAvailable,
  }) = _KycReviewDocument;
}

/// A submission in the admin's review queue.
@Freezed(fromJson: false, toJson: false)
abstract class KycReview with _$KycReview {
  const factory KycReview({
    required int id,
    required int userId,
    required String nickname,
    required String email,
    required KycVerificationStatus status,
    DateTime? submittedAt,
    DateTime? decidedAt,
    int? reviewedBy,
    String? decisionNote,
    @Default([]) List<KycReviewDocument> documents,

    /// For a suspected duplicate, the account already verified with the same
    /// document (EG-844).
    int? duplicateOfUserId,
  }) = _KycReview;

  const KycReview._();

  bool get isDuplicateSuspected => status == .duplicateSuspected;

  /// Only a submission waiting for a person can be approved; a suspected
  /// duplicate is decided by rejecting it.
  bool get canApprove => status == .pending;

  KycReviewDocument? documentOf(KycDocumentKind kind) =>
      documents.where((d) => d.kind == kind).firstOrNull;
}

/// What a reviewer read off the identity document to approve it (EG-844).
/// The server keeps only a keyed fingerprint of it.
@Freezed(fromJson: false, toJson: false)
abstract class KycApproval with _$KycApproval {
  const factory KycApproval({
    /// ISO 3166-1 alpha-2, the issuing country.
    required String country,
    required KycIdDocumentType documentType,
    required String documentNumber,
  }) = _KycApproval;
}

/// Why a submission is sent back. At least one of the three says something.
@Freezed(fromJson: false, toJson: false)
abstract class KycRejection with _$KycRejection {
  const factory KycRejection({
    String? idDocumentReason,
    String? selfieReason,
    String? note,
  }) = _KycRejection;

  const KycRejection._();

  bool get isEmpty => [
    idDocumentReason,
    selfieReason,
    note,
  ].every((text) => text == null || text.trim().isEmpty);
}
