import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';

import 'kyc_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<KycDocumentModel, KycDocument>(
    fields: [Field('uploadedAt', custom: KycMapper.documentUploadedAt)],
  ),
  MapType<KycStandingModel, KycStanding>(
    fields: [
      Field('isVerified', from: 'verified'),
      Field('submittedAt', custom: KycMapper.submittedAt),
      Field('decidedAt', custom: KycMapper.decidedAt),
    ],
  ),
], converters: _kycConverters)
class KycMapper extends $KycMapper {
  const KycMapper();

  static DateTime? documentUploadedAt(KycDocumentModel model) =>
      _millis(model.uploadedAt);

  static DateTime? submittedAt(KycStandingModel model) =>
      _millis(model.submittedAt);

  static DateTime? decidedAt(KycStandingModel model) =>
      _millis(model.decidedAt);

  static DateTime? _millis(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
}

const _kycConverters = [
  TypeConverter<KycModelStatus, KycStatus>(decodeKycStatus),
  TypeConverter<KycDocumentModelKind, KycDocumentKind>(decodeKycDocumentKind),
  TypeConverter<KycDocumentModelStatus, KycDocumentStatus>(
    decodeKycDocumentStatus,
  ),
];

KycStatus decodeKycStatus(KycModelStatus wire) => switch (wire) {
  .NOT_STARTED => .notStarted,
  .DRAFT => .draft,
  .IN_REVIEW => .inReview,
  .APPROVED => .approved,
  .REJECTED => .rejected,
};

KycDocumentKind decodeKycDocumentKind(KycDocumentModelKind wire) =>
    switch (wire) {
      .ID_DOCUMENT => .idDocument,
      .SELFIE => .selfie,
    };

KycDocumentStatus decodeKycDocumentStatus(KycDocumentModelStatus wire) =>
    switch (wire) {
      .UPLOADED => .uploaded,
      .ACCEPTED => .accepted,
      .REJECTED => .rejected,
    };

/// The wire name for a document kind, for the query parameter that names it.
String encodeKycDocumentKind(KycDocumentKind kind) => switch (kind) {
  .idDocument => 'ID_DOCUMENT',
  .selfie => 'SELFIE',
};

KycStanding kycStandingModelToEntity(KycStandingModel source) =>
    const KycMapper().convert<KycStandingModel, KycStanding>(source);
