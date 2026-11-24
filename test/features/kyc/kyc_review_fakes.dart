import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_review_repository.dart';

const _documents = [
  KycReviewDocument(
    kind: .idDocument,
    status: .uploaded,
    contentType: 'image/jpeg',
    sizeBytes: 1000,
  ),
  KycReviewDocument(
    kind: .selfie,
    status: .uploaded,
    contentType: 'image/jpeg',
    sizeBytes: 1000,
  ),
];

KycReview pendingReview({int id = 11, int userId = 7}) => KycReview(
  id: id,
  userId: userId,
  nickname: 'Magnus',
  email: 'magnus@example.com',
  status: .pending,
  submittedAt: DateTime(2026, 11, 24, 12, 30),
  documents: _documents,
);

KycReview duplicateReview({int id = 12, int userId = 8, int matchId = 3}) =>
    KycReview(
      id: id,
      userId: userId,
      nickname: 'Hikaru',
      email: 'hikaru@example.com',
      status: .duplicateSuspected,
      submittedAt: DateTime(2026, 11, 24, 13),
      documents: _documents,
      duplicateOfUserId: matchId,
    );

/// An in-memory review queue: a decision moves the submission the way the
/// server would — out of [queues] for its status, into the one it lands in —
/// and records what it was sent.
///
/// [approveRefusal] makes every approval fail with that exception, and
/// [duplicateOf] makes an approval come back held as a suspected duplicate of
/// that account instead of approved.
class FakeKycReviewRepository implements KycReviewRepository {
  FakeKycReviewRepository({
    List<KycReview> pending = const [],
    List<KycReview> duplicates = const [],
    this.approveRefusal,
    this.duplicateOf,
  }) : queues = {
         KycVerificationStatus.pending: [...pending],
         KycVerificationStatus.duplicateSuspected: [...duplicates],
       };

  final Map<KycVerificationStatus, List<KycReview>> queues;
  final KycReviewException? approveRefusal;
  final int? duplicateOf;

  final List<KycVerificationStatus> reads = [];
  final List<(int, KycApproval)> approvals = [];
  final List<(int, KycRejection)> rejections = [];

  @override
  Future<List<KycReview>> queue(KycVerificationStatus status) async {
    reads.add(status);

    return [...?queues[status]];
  }

  @override
  Future<KycReview> approve(int id, KycApproval approval) async {
    approvals.add((id, approval));

    if (approveRefusal case final refusal?) throw refusal;

    final review = _take(id);
    final decided = switch (duplicateOf) {
      final matchId? => review.copyWith(
        status: .duplicateSuspected,
        duplicateOfUserId: matchId,
      ),
      null => review.copyWith(status: .approved),
    };

    queues[decided.status]?.add(decided);

    return decided;
  }

  @override
  Future<KycReview> reject(int id, KycRejection rejection) async {
    rejections.add((id, rejection));

    return _take(id).copyWith(status: .rejected);
  }

  @override
  Future<String> documentUrl(int id, KycDocumentKind kind) async =>
      'https://files.test/$id/${kind.name}';

  KycReview _take(int id) {
    final queue = queues.values.firstWhere(
      (rows) => rows.any((row) => row.id == id),
    );

    final review = queue.firstWhere((row) => row.id == id);

    queue.remove(review);

    return review;
  }
}
