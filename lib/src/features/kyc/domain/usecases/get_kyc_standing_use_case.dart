import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_repository.dart';

class GetKycStandingUseCase {
  const GetKycStandingUseCase({required this._repository});

  final KycRepository _repository;

  Future<KycStanding> call() => _repository.getStanding();
}
