import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/kyc/data/mappers/kyc_mapper.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';

import 'kyc_review_mapper.auto_mappr.dart';

/// The review queue's wire shapes to entities and back (EG-844). Statuses and
/// document types cross through the converters, epoch milliseconds through
/// the custom fields.
@AutoMappr([
  MapType<KycReviewDocumentModel, KycReviewDocument>(
    fields: [Field('uploadedAt', custom: KycReviewMapper.documentUploadedAt)],
  ),
  MapType<KycReviewModel, KycReview>(
    fields: [
      Field('submittedAt', custom: KycReviewMapper.submittedAt),
      Field('decidedAt', custom: KycReviewMapper.decidedAt),
    ],
  ),
  MapType<KycApproval, KycApproveRequestModel>(),
  MapType<KycRejection, KycRejectRequestModel>(),
], converters: _kycReviewConverters)
class KycReviewMapper extends $KycReviewMapper {
  const KycReviewMapper();

  static DateTime? documentUploadedAt(KycReviewDocumentModel model) =>
      _millis(model.uploadedAt);

  static DateTime? submittedAt(KycReviewModel model) =>
      _millis(model.submittedAt);

  static DateTime? decidedAt(KycReviewModel model) => _millis(model.decidedAt);

  static DateTime? _millis(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
}

const _kycReviewConverters = [
  TypeConverter<KycVerificationModelStatus, KycVerificationStatus>(
    decodeKycVerificationStatus,
  ),
  TypeConverter<KycDocumentModelKind, KycDocumentKind>(decodeKycDocumentKind),
  TypeConverter<KycDocumentModelStatus, KycDocumentStatus>(
    decodeKycDocumentStatus,
  ),
  TypeConverter<KycIdDocumentType, KycIdDocumentModelType>(
    encodeKycIdDocumentType,
  ),
];

KycVerificationStatus decodeKycVerificationStatus(
  KycVerificationModelStatus wire,
) => switch (wire) {
  .DRAFT => .draft,
  .PENDING => .pending,
  .APPROVED => .approved,
  .REJECTED => .rejected,
  .DUPLICATE_SUSPECTED => .duplicateSuspected,
};

/// The wire word of a status, for the queue's `status` query parameter.
String encodeKycVerificationStatus(KycVerificationStatus status) =>
    switch (status) {
      .draft => 'DRAFT',
      .pending => 'PENDING',
      .approved => 'APPROVED',
      .rejected => 'REJECTED',
      .duplicateSuspected => 'DUPLICATE_SUSPECTED',
    };

KycIdDocumentModelType encodeKycIdDocumentType(KycIdDocumentType type) =>
    switch (type) {
      .passport => .PASSPORT,
      .idCard => .ID_CARD,
      .drivingLicence => .DRIVING_LICENCE,
      .residencePermit => .RESIDENCE_PERMIT,
    };

const _mapper = KycReviewMapper();

KycReview kycReviewModelToEntity(KycReviewModel source) =>
    _mapper.convert<KycReviewModel, KycReview>(source);

KycApproveRequestModel kycApprovalToModel(KycApproval source) =>
    _mapper.convert<KycApproval, KycApproveRequestModel>(source);

KycRejectRequestModel kycRejectionToModel(KycRejection source) =>
    _mapper.convert<KycRejection, KycRejectRequestModel>(source);
