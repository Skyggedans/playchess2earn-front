import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class GetReferralPreviewUseCase {
  const GetReferralPreviewUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<ReferralPreview> call({required String code}) =>
      _repository.getPreview(code);
}
