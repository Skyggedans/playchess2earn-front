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
    DateTime? paidAt,
    double stake = 1,
    bool isRated = true,
    bool isTournament = false,
    GameSide? winnerSide = .white,
    int roundNumber = 1,
    int roundCount = 1,
    bool isAnnulled = false,
    String? tournamentName,
    bool isBookmarked = false,
  }) => ProfileGame(
    id: 'g',
    variant: variant,
    speed: speed,
    timeBase: base,
    timeIncrement: inc,
    opponentNickname: 'rival',
    opponentRating: 1500,
    side: GameSide.white,
    winnerSide: winnerSide,
    ratingDelta: 12,
    stake: stake,
    money: 1,
    isRated: isRated,
    isTournament: isTournament,
    playedAt: DateTime(2026, 6, 1),
    fairPlayRefund: refund,
    fairPlayCaseId: caseId,
    fairPlayRatingRestored: ratingRestored,
    fairPlayRefundPaidAt: paidAt,
    roundNumber: roundNumber,
    roundCount: roundCount,
    isAnnulled: isAnnulled,
    tournamentName: tournamentName,
    isBookmarked: isBookmarked,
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

  test('a refund keeps the moment it was paid', () {
    final row = recentGameFromProfile(
      game(refund: 10.5, caseId: 1531, paidAt: DateTime(2026, 6, 16, 9, 12)),
    ).fairPlay;

    expect(row?.paidAt, DateTime(2026, 6, 16, 9, 12));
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

  group('a round of a series (EG-490)', () {
    test('a single-round game names no round, and looks as it always did', () {
      final row = recentGameFromProfile(game());

      expect(row.round, isNull);
      expect(row.result, GameResult.win);
    });

    test('a round of a series names its own number', () {
      expect(
        recentGameFromProfile(game(roundNumber: 2, roundCount: 3)).round,
        2,
      );
    });

    test('the first round of a series is named too', () {
      // Round 1 of three is not "the game": without the label it would read as
      // a game of its own next to rows that do carry one.
      expect(
        recentGameFromProfile(game(roundNumber: 1, roundCount: 3)).round,
        1,
      );
    });

    test('an annulled round is nobody\'s win', () {
      // The board still says white won it, and white is who this row is about.
      // A fair-play verdict took the result away, so it counts as neither.
      final row = recentGameFromProfile(game(isAnnulled: true));

      expect(row.result, GameResult.annulled);
    });

    test('an annulled round is nobody\'s loss either', () {
      final row = recentGameFromProfile(
        game(winnerSide: .black, isAnnulled: true),
      );

      expect(row.result, GameResult.annulled);
    });

    test('a drawn round that was annulled is annulled, not a draw', () {
      final row = recentGameFromProfile(
        game(winnerSide: null, isAnnulled: true),
      );

      expect(row.result, GameResult.annulled);
    });

    test('the row keeps the moment the round ended, for ordering', () {
      expect(recentGameFromProfile(game()).playedAt, DateTime(2026, 6, 1));
    });

    /// Both of these were hardcoded empty for want of a column, which is why
    /// the Bookmarks filter counted a structural zero and the slot drawn for a
    /// tournament's name was a branch never entered (EG-655).
    test('a tournament round carries the tournament name off the wire', () {
      final row = recentGameFromProfile(
        game(isTournament: true, tournamentName: 'Nordwing Open'),
      );

      expect(row.tournament, 'Nordwing Open');
    });

    test('an ordinary game carries none', () {
      expect(recentGameFromProfile(game()).tournament, isNull);
    });

    test('a bookmarked game comes through bookmarked', () {
      expect(
        recentGameFromProfile(game(isBookmarked: true)).isBookmarked,
        isTrue,
      );
      expect(recentGameFromProfile(game()).isBookmarked, isFalse);
    });
  });
}
