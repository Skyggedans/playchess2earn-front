import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class LinkLichessUseCase {
  LinkLichessUseCase({required this._repository});

  final OnboardingRepository _repository;

  Future<LinkedAccount> call() => _repository.linkLichess();
}
