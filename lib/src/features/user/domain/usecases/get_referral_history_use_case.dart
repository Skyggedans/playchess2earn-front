import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class GetReferralHistoryUseCase {
  const GetReferralHistoryUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<List<ReferralHistoryEntry>> call() => _repository.getHistory();
}
