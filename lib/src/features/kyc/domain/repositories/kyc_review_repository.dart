import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';

/// The admin review queue (`/admin/kyc/**`, ADMIN only). Every refusal throws
/// a `KycReviewException`.
abstract interface class KycReviewRepository {
  /// The submissions in [status], oldest first.
  Future<List<KycReview>> queue(KycVerificationStatus status);

  /// Approves [id] with the document read off its photograph. Answers the
  /// submission as it now stands — [KycVerificationStatus.duplicateSuspected]
  /// rather than approved when another account was verified with the same
  /// document.
  Future<KycReview> approve(int id, KycApproval approval);

  Future<KycReview> reject(int id, KycRejection rejection);

  /// A short-lived link to one photograph of [id].
  Future<String> documentUrl(int id, KycDocumentKind kind);
}
