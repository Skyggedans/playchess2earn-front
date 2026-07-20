import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class ClaimReferralUseCase {
  const ClaimReferralUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<void> call({required String code}) => _repository.claim(code);
}
