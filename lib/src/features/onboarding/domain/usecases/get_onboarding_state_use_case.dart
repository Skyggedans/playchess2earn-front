import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class GetOnboardingStateUseCase {
  GetOnboardingStateUseCase({required this._repository});

  final OnboardingRepository _repository;

  Future<OnboardingState> call() => _repository.getState();
}
