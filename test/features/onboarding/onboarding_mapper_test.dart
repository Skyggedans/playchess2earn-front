import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/onboarding/data/mappers/onboarding_mapper.dart';
import 'package:playchess2earn/src/features/onboarding/data/models/onboarding_models.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';

void main() {
  test(
    'linked account maps the platform wire to the enum and keeps the seed',
    () {
      const model = LinkedAccountModel(
        platform: 'LICHESS',
        username: 'magnus',
        verified: true,
        blitz: 2400,
        seedPreview: 2350,
        seedSpeed: 'BLITZ',
      );

      final entity = linkedAccountModelToEntity(model);

      expect(entity.platform, LinkPlatform.lichess);
      expect(entity.username, 'magnus');
      expect(entity.verified, isTrue);
      expect(entity.blitz, 2400);
      expect(entity.seedPreview, 2350);
      expect(entity.seedSpeed, 'BLITZ');
    },
  );

  test('onboarding state maps its nested links', () {
    const model = OnboardingStateModel(
      completed: false,
      links: [
        LinkedAccountModel(
          platform: 'CHESSDOTCOM',
          username: 'alice',
          verified: true,
        ),
      ],
    );

    final entity = onboardingStateModelToEntity(model);

    expect(entity.completed, isFalse);
    expect(entity.links.single.platform, LinkPlatform.chesscom);
    expect(entity.links.single.username, 'alice');
  });

  test('onboarding state carries the settlement rake it was sent', () {
    const model = OnboardingStateModel(completed: true, settlementRakeBps: 700);

    expect(onboardingStateModelToEntity(model).settlementRakeBps, 700);
  });

  test('onboarding state from a server that sends no rake has none', () {
    final model = OnboardingStateModel.fromJson(const {'completed': false});

    expect(onboardingStateModelToEntity(model).settlementRakeBps, isNull);
  });

  test('chess.com verify maps its optional nested account', () {
    const verified = ChessComVerifyModel(
      verified: true,
      account: LinkedAccountModel(
        platform: 'CHESSDOTCOM',
        username: 'alice',
        verified: true,
      ),
    );

    final entity = chessComVerifyModelToEntity(verified);

    expect(entity.verified, isTrue);
    expect(entity.account?.platform, LinkPlatform.chesscom);

    const notYet = ChessComVerifyModel(verified: false);

    expect(chessComVerifyModelToEntity(notYet).account, isNull);
  });
}
