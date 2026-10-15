import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/kyc/data/mappers/kyc_mapper.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';

void main() {
  test('a standing carries everything the screen draws itself from', () {
    final entity = kycStandingModelToEntity(
      const KycStandingModel(
        status: .IN_REVIEW,
        verified: false,
        reviewEtaHours: 2,
        canSubmit: false,
        maxDocumentBytes: 4194304,
        acceptedContentTypes: ['image/jpeg'],
        submittedAt: 1781000000000,
        documents: [
          KycDocumentModel(
            kind: .ID_DOCUMENT,
            status: .UPLOADED,
            uploadedAt: 1781000000000,
          ),
        ],
      ),
    );

    expect(entity.status, KycStatus.inReview);
    expect(entity.isVerified, isFalse);
    expect(entity.reviewEtaHours, 2);
    expect(entity.maxDocumentBytes, 4194304);
    expect(entity.acceptedContentTypes, ['image/jpeg']);
    expect(
      entity.submittedAt,
      DateTime.fromMillisecondsSinceEpoch(1781000000000),
    );
    expect(entity.documents.single.kind, KycDocumentKind.idDocument);
    expect(entity.documentOf(KycDocumentKind.selfie), isNull);
    expect(entity.hasBoth, isFalse);
  });

  test('an account with nothing submitted decodes without a decision', () {
    // Every optional field is omitted rather than sent null, so all of them
    // have to default — an older or emptier payload must not throw.
    final entity = kycStandingModelToEntity(
      const KycStandingModel(
        status: .NOT_STARTED,
        verified: false,
        reviewEtaHours: 2,
        canSubmit: false,
        maxDocumentBytes: 1,
      ),
    );

    expect(entity.status, KycStatus.notStarted);
    expect(entity.documents, isEmpty);
    expect(entity.submittedAt, isNull);
    expect(entity.decidedAt, isNull);
    expect(entity.decisionNote, isNull);
  });

  test('a refusal keeps which document failed and why', () {
    final entity = kycStandingModelToEntity(
      const KycStandingModel(
        status: .REJECTED,
        verified: false,
        reviewEtaHours: 2,
        canSubmit: false,
        maxDocumentBytes: 1,
        decidedAt: 1781000000000,
        documents: [
          KycDocumentModel(
            kind: .ID_DOCUMENT,
            status: .REJECTED,
            rejectionReason: 'The number is not readable.',
          ),
          KycDocumentModel(kind: .SELFIE, status: .ACCEPTED),
        ],
      ),
    );

    final id = entity.documentOf(KycDocumentKind.idDocument)!;

    expect(id.status, KycDocumentStatus.rejected);
    expect(id.rejectionReason, 'The number is not readable.');
    expect(
      entity.documentOf(KycDocumentKind.selfie)!.status,
      KycDocumentStatus.accepted,
    );
    expect(entity.hasBoth, isTrue);
  });

  test('a document carries its own file name', () {
    final entity = kycStandingModelToEntity(
      const KycStandingModel(
        status: .DRAFT,
        verified: false,
        reviewEtaHours: 2,
        canSubmit: false,
        maxDocumentBytes: 1,
        documents: [
          KycDocumentModel(
            kind: .ID_DOCUMENT,
            status: .UPLOADED,
            fileName: 'passport.jpg',
          ),
          KycDocumentModel(kind: .SELFIE, status: .UPLOADED),
        ],
      ),
    );

    expect(entity.documentOf(.idDocument)!.fileName, 'passport.jpg');
    expect(entity.documentOf(.selfie)!.fileName, isNull);
  });

  test('a document kind goes back out under the name the server knows', () {
    expect(encodeKycDocumentKind(KycDocumentKind.idDocument), 'ID_DOCUMENT');
    expect(encodeKycDocumentKind(KycDocumentKind.selfie), 'SELFIE');
  });
}
