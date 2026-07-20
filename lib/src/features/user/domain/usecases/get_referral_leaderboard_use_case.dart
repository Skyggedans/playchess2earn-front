import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class GetReferralLeaderboardUseCase {
  const GetReferralLeaderboardUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<ReferralLeaderboard> call() => _repository.getLeaderboard();
}
