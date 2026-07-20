import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class SetReferralPrivacyUseCase {
  const SetReferralPrivacyUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<ReferralSummary> call({required ReferralLeaderboardPrivacy privacy}) =>
      _repository.setPrivacy(privacy);
}
