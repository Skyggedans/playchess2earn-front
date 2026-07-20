import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class RecordReferralVisitUseCase {
  const RecordReferralVisitUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<void> call({required String code}) => _repository.recordVisit(code);
}
