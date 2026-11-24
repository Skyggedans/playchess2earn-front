import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_review_repository.dart';

/// An issuing country as the server accepts it: two letters.
final _countryPattern = RegExp(r'^[A-Z]{2}$');

/// The longest document number the server accepts.
const kycDocumentNumberMaxLength = 64;

/// Whether [approval] says enough to be sent: a two-letter country and a
/// number, after the trimming [ApproveKycUseCase] does.
bool isKycApprovalComplete(KycApproval approval) {
  final number = approval.documentNumber.trim();

  return _countryPattern.hasMatch(approval.country.trim().toUpperCase()) &&
      number.isNotEmpty &&
      number.length <= kycDocumentNumberMaxLength;
}

class GetKycQueueUseCase {
  const GetKycQueueUseCase({required this._repository});

  final KycReviewRepository _repository;

  Future<List<KycReview>> call(KycVerificationStatus status) =>
      _repository.queue(status);
}

class ApproveKycUseCase {
  const ApproveKycUseCase({required this._repository});

  final KycReviewRepository _repository;

  /// Sends the country upper-cased and both fields trimmed; the server
  /// normalises the number further itself.
  Future<KycReview> call(int id, KycApproval approval) => _repository.approve(
    id,
    approval.copyWith(
      country: approval.country.trim().toUpperCase(),
      documentNumber: approval.documentNumber.trim(),
    ),
  );
}

class RejectKycUseCase {
  const RejectKycUseCase({required this._repository});

  final KycReviewRepository _repository;

  /// Blank reasons are sent as absent, so the server never stores an empty
  /// sentence as a reason.
  Future<KycReview> call(int id, KycRejection rejection) => _repository.reject(
    id,
    KycRejection(
      idDocumentReason: _orNull(rejection.idDocumentReason),
      selfieReason: _orNull(rejection.selfieReason),
      note: _orNull(rejection.note),
    ),
  );

  static String? _orNull(String? text) {
    final trimmed = text?.trim();

    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

class GetKycDocumentUrlUseCase {
  const GetKycDocumentUrlUseCase({required this._repository});

  final KycReviewRepository _repository;

  Future<String> call(int id, KycDocumentKind kind) =>
      _repository.documentUrl(id, kind);
}
