import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/onboarding/data/models/onboarding_models.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';

import 'onboarding_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<LinkedAccountModel, LinkedAccount>(),
    MapType<OnboardingStateModel, OnboardingState>(),
    MapType<ChessComChallengeModel, ChessComChallenge>(),
    MapType<ChessComVerifyModel, ChessComVerifyResult>(),
  ],
  converters: [TypeConverter<String, LinkPlatform>(decodeLinkPlatform)],
)
class OnboardingMapper extends $OnboardingMapper {}

LinkPlatform decodeLinkPlatform(String wire) => linkPlatformFromWire(wire);

OnboardingState onboardingStateModelToEntity(OnboardingStateModel source) =>
    OnboardingMapper().convert<OnboardingStateModel, OnboardingState>(source);

LinkedAccount linkedAccountModelToEntity(LinkedAccountModel source) =>
    OnboardingMapper().convert<LinkedAccountModel, LinkedAccount>(source);

ChessComChallenge chessComChallengeModelToEntity(
  ChessComChallengeModel source,
) => OnboardingMapper().convert<ChessComChallengeModel, ChessComChallenge>(
  source,
);

ChessComVerifyResult chessComVerifyModelToEntity(ChessComVerifyModel source) =>
    OnboardingMapper().convert<ChessComVerifyModel, ChessComVerifyResult>(
      source,
    );
