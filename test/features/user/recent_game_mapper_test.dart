// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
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
    double stake = 1,
    bool isRated = true,
    bool isTournament = false,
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
    stake: stake,
    money: 1,
    isRated: isRated,
    isTournament: isTournament,
    playedAt: DateTime(2026, 6, 1),
    fairPlayRefund: refund,
    fairPlayCaseId: caseId,
    fairPlayRatingRestored: ratingRestored,
  );

  test(
    'GR-SCORE-07: a free tournament game is rated, because the server said so',
    () {
      // The mapper used to read `stake > 0`, which is half the backend's rule: a
      // tournament game carries no stake because the tournament holds the money.
      // Every arena game came through as casual, and GamePlayers hides a casual
      // game's rating delta — so the change it had genuinely earned was hidden
      // behind the wrong label.
      final row = recentGameFromProfile(
        game(stake: 0, isRated: true, isTournament: true),
      );

      expect(row.kind, GameKind.tournament);
      expect(row.ratingDelta, 12);
    },
  );

  test('a staked game outside a tournament is rated', () {
    expect(
      recentGameFromProfile(game(stake: 5, isRated: true)).kind,
      GameKind.rated,
    );
  });

  test('a free game the server did not rate is casual', () {
    expect(
      recentGameFromProfile(game(stake: 0, isRated: false)).kind,
      GameKind.casual,
    );
  });

  test('the tournament NAME is not invented from the fact', () {
    // The slot draws a tournament's name under a trophy icon, and only the fact
    // is on the wire. The row already says TOURNAMENT on its chip.
    expect(recentGameFromProfile(game(isTournament: true)).tournament, isNull);
  });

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
