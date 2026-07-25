import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class CompleteOnboardingUseCase {
  CompleteOnboardingUseCase({required this._repository});

  final OnboardingRepository _repository;

  Future<OnboardingState> call({
    StrengthLevel? level,
    required bool recordCamera,
    required bool recordScreen,
  }) => _repository.complete(
    level: level,
    recordCamera: recordCamera,
    recordScreen: recordScreen,
  );
}
