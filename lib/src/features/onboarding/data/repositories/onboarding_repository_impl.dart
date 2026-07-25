import 'package:playchess2earn/src/features/onboarding/data/datasources/onboarding_remote_datasource.dart';
import 'package:playchess2earn/src/features/onboarding/data/mappers/onboarding_mapper.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl({required this._remoteDataSource});

  final OnboardingRemoteDataSource _remoteDataSource;

  @override
  Future<OnboardingState> getState() async =>
      onboardingStateModelToEntity(await _remoteDataSource.getState());

  @override
  Future<LinkedAccount> linkLichess() async =>
      linkedAccountModelToEntity(await _remoteDataSource.linkLichess());

  @override
  Future<ChessComChallenge> startChessComLink(String username) async =>
      chessComChallengeModelToEntity(
        await _remoteDataSource.startChessCom(username),
      );

  @override
  Future<ChessComVerifyResult> verifyChessComLink() async =>
      chessComVerifyModelToEntity(await _remoteDataSource.verifyChessCom());

  @override
  Future<OnboardingState> complete({
    StrengthLevel? level,
    required bool recordCamera,
    required bool recordScreen,
  }) async => onboardingStateModelToEntity(
    await _remoteDataSource.complete(
      selfAssessedLevel: level?.wire,
      recordCamera: recordCamera,
      recordScreen: recordScreen,
    ),
  );
}
