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
    double? refund,
    int? caseId,
    int? ratingRestored,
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
    fairPlayRefund: refund,
    fairPlayCaseId: caseId,
    fairPlayRatingRestored: ratingRestored,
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

  /// Both halves or neither: an amount with no case cannot be explained to the
  /// player, and a case with no amount is not a refund.
  test('a fair-play refund travels as one all-or-nothing record', () {
    final row = recentGameFromProfile(
      game(refund: 10.5, caseId: 1531, ratingRestored: 8),
    ).fairPlay;

    expect(row?.amount, 10.5);
    expect(row?.caseId, 1531);
    expect(row?.ratingRestored, 8);
  });

  test('an ordinary game carries no refund', () {
    expect(recentGameFromProfile(game()).fairPlay, isNull);
  });

  /// The money moved even when there was no rating history to measure a loss
  /// against — a casual game, or one from before the backfill.
  test('a refund with no rating restored is still a refund', () {
    final row = recentGameFromProfile(
      game(refund: 10.0, caseId: 1531),
    ).fairPlay;

    expect(row?.amount, 10.0);
    expect(row?.ratingRestored, isNull);
  });

  test('half a refund is no refund', () {
    // Defensive: the server sends both or neither, and a row that somehow
    // carried one would render a card it cannot explain.
    expect(recentGameFromProfile(game(refund: 10.0)).fairPlay, isNull);
    expect(recentGameFromProfile(game(caseId: 1531)).fairPlay, isNull);
  });
}
