import 'package:freezed_annotation/freezed_annotation.dart';

part 'kyc.freezed.dart';

/// Where the account stands in identity verification.
enum KycStatus { notStarted, draft, inReview, approved, rejected }

/// Which of the two photographs a document is.
enum KycDocumentKind { idDocument, selfie }

/// What a reviewer made of one photograph.
enum KycDocumentStatus { uploaded, accepted, rejected }

/// One uploaded photograph, as its owner sees it.
///
/// There is deliberately no link to the file. It was uploaded from this device
/// and does not need handing back, and a link to a passport photograph outlives
/// the screenshot somebody takes of it.
@Freezed(fromJson: false, toJson: false)
abstract class KycDocument with _$KycDocument {
  const factory KycDocument({
    required KycDocumentKind kind,
    required KycDocumentStatus status,
    DateTime? uploadedAt,

    /// Why this one has to be taken again, in the reviewer's own words.
    String? rejectionReason,

    /// The uploaded file's own name, null when unknown or purged.
    String? fileName,
  }) = _KycDocument;
}

/// Everything the verification screen draws itself from.
///
/// [maxDocumentBytes] and [acceptedContentTypes] come from here rather than
/// being discovered by provoking a refusal: the numbers a screen shows should
/// come from a status payload, never out of an error body.
@Freezed(fromJson: false, toJson: false)
abstract class KycStanding with _$KycStanding {
  const factory KycStanding({
    required KycStatus status,
    required bool isVerified,
    required int reviewEtaHours,
    required bool canSubmit,
    required int maxDocumentBytes,
    @Default([]) List<KycDocument> documents,
    @Default([]) List<String> acceptedContentTypes,
    DateTime? submittedAt,
    DateTime? decidedAt,
    String? decisionNote,
  }) = _KycStanding;

  const KycStanding._();

  KycDocument? documentOf(KycDocumentKind kind) =>
      documents.where((d) => d.kind == kind).firstOrNull;

  bool get hasBoth =>
      KycDocumentKind.values.every((kind) => documentOf(kind) != null);
}
