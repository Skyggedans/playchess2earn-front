import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/kyc/data/api/kyc_review_api.dart';
import 'package:playchess2earn/src/features/kyc/data/mappers/kyc_mapper.dart';
import 'package:playchess2earn/src/features/kyc/data/mappers/kyc_review_mapper.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_review_repository.dart';

class KycReviewRepositoryImpl implements KycReviewRepository {
  const KycReviewRepositoryImpl({required this._api});

  final KycReviewApi _api;

  @override
  Future<List<KycReview>> queue(KycVerificationStatus status) =>
      _guard(() async {
        final models = await _api.queue(encodeKycVerificationStatus(status));

        return models.map(kycReviewModelToEntity).toList();
      });

  @override
  Future<KycReview> approve(int id, KycApproval approval) => _guard(
    () async => kycReviewModelToEntity(
      await _api.approve(id, kycApprovalToModel(approval)),
    ),
  );

  @override
  Future<KycReview> reject(int id, KycRejection rejection) => _guard(
    () async => kycReviewModelToEntity(
      await _api.reject(id, kycRejectionToModel(rejection)),
    ),
  );

  @override
  Future<String> documentUrl(int id, KycDocumentKind kind) => _guard(
    () async => (await _api.documentUrl(id, encodeKycDocumentKind(kind))).url,
  );

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw KycReviewException(
        statusCode: error.response?.statusCode,
        message: apiErrorMessageOf(error),
      );
    }
  }
}
