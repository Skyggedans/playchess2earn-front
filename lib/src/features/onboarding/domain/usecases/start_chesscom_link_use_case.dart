import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class StartChessComLinkUseCase {
  StartChessComLinkUseCase({required this._repository});

  final OnboardingRepository _repository;

  Future<ChessComChallenge> call(String username) =>
      _repository.startChessComLink(username);
}
