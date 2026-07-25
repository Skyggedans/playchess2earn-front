import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game_mapper.dart';

void main() {
  ProfileGame game({
    GameVariant variant = GameVariant.classic,
    GameSpeedClass speed = GameSpeedClass.blitz,
    int base = 300000,
    int inc = 8000,
  }) => ProfileGame(
    id: 'g',
    variant: variant,
    speed: speed,
    timeBase: base,
    timeIncrement: inc,
    opponentNickname: 'rival',
    opponentRating: 1500,
    side: GameSide.white,
    winnerSide: GameSide.white,
    ratingDelta: 12,
    stake: 1,
    money: 1,
    playedAt: DateTime(2026, 6, 1),
  );

  test('time control reduces wire milliseconds to minutes+seconds', () {
    expect(recentGameFromProfile(game()).timeControl, '5+8');
    expect(recentGameFromProfile(game(base: 60000, inc: 0)).timeControl, '1+0');
  });

  test('classic mode key uses the server speed bucket (not re-derived)', () {
    expect(
      recentGameFromProfile(game(speed: GameSpeedClass.bullet)).mode,
      'Bullet',
    );
    expect(
      recentGameFromProfile(game(speed: GameSpeedClass.rapid)).mode,
      'Rapid',
    );
  });

  test('non-classic variant maps to the variant key', () {
    expect(
      recentGameFromProfile(game(variant: GameVariant.atomic)).mode,
      'Atomic',
    );
  });
}
