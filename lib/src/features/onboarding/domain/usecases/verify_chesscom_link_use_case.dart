import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class VerifyChessComLinkUseCase {
  VerifyChessComLinkUseCase({required this._repository});

  final OnboardingRepository _repository;

  Future<ChessComVerifyResult> call() => _repository.verifyChessComLink();
}
