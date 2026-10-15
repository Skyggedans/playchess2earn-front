// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'kyc.freezed.dart';
part 'kyc.g.dart';

/// Mirrors the backend `KycStatus`.
enum KycModelStatus { NOT_STARTED, DRAFT, IN_REVIEW, APPROVED, REJECTED }

/// Mirrors the backend `KycDocumentKind`.
enum KycDocumentModelKind { ID_DOCUMENT, SELFIE }

/// Mirrors the backend `KycDocumentStatus`.
enum KycDocumentModelStatus { UPLOADED, ACCEPTED, REJECTED }

/// One document inside `GET /kyc`.
@Freezed(copyWith: false, equal: false)
abstract class KycDocumentModel with _$KycDocumentModel {
  const factory KycDocumentModel({
    required KycDocumentModelKind kind,
    required KycDocumentModelStatus status,
    int? uploadedAt,
    String? rejectionReason,

    /// The uploaded file's own name, null when unknown or purged.
    String? fileName,
  }) = _KycDocumentModel;

  factory KycDocumentModel.fromJson(Map<String, dynamic> json) =>
      _$KycDocumentModelFromJson(json);
}

/// Wire model for `GET /kyc`, and for what the two writes answer.
///
/// Nulls are omitted rather than sent, so every optional field defaults.
@Freezed(copyWith: false, equal: false)
abstract class KycStandingModel with _$KycStandingModel {
  const factory KycStandingModel({
    required KycModelStatus status,
    required bool verified,
    required int reviewEtaHours,
    required bool canSubmit,
    required int maxDocumentBytes,
    @Default([]) List<KycDocumentModel> documents,
    @Default([]) List<String> acceptedContentTypes,
    int? submittedAt,
    int? decidedAt,
    String? decisionNote,
  }) = _KycStandingModel;

  factory KycStandingModel.fromJson(Map<String, dynamic> json) =>
      _$KycStandingModelFromJson(json);
}
