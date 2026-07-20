import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class GetReferralSummaryUseCase {
  const GetReferralSummaryUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<ReferralSummary> call() => _repository.getSummary();
}
