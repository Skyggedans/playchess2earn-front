import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class GetReferralInvitesUseCase {
  const GetReferralInvitesUseCase({required this._repository});

  final ReferralRepository _repository;

  Future<List<ReferralInvite>> call() => _repository.getInvites();
}
