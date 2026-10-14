import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_game_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';

/// One `GameHistoryDto` row as a backend from before EG-490 sends it: no
/// round, no round count, no annulment.
Map<String, dynamic> _row() => {
  'id': 'g-1',
  'variant': 'CLASSIC',
  'speed': 'BLITZ',
  'timeBase': 300000,
  'timeIncrement': 0,
  'opponentNickname': 'qwerty56',
  'opponentRating': 1300,
  'side': 'WHITE',
  'winnerSide': 'WHITE',
  'ratingDelta': 8,
  'stake': 10,
  'money': 10,
  'playedAt': 1787227200000,
  'isRated': true,
};

void main() {
  test('a backend that predates rounds reads as one round, not annulled', () {
    // The fields are additive: a client deployed first talks to the old
    // backend, and every row it gets must still decode — as the single-round
    // game it is.
    final game = profileGameModelToEntity(ProfileGameModel.fromJson(_row()));

    expect(game.roundNumber, 1);
    expect(game.roundCount, 1);
    expect(game.isAnnulled, isFalse);
  });

  test('a round of a series carries its number, the count and the verdict', () {
    final game = profileGameModelToEntity(
      ProfileGameModel.fromJson({
        ..._row(),
        'roundNumber': 2,
        'roundCount': 3,
        'annulled': true,
      }),
    );

    expect(game.id, 'g-1');
    expect(game.roundNumber, 2);
    expect(game.roundCount, 3);
    expect(game.isAnnulled, isTrue);
  });

  test('the round ends when the row says it was played', () {
    final game = profileGameModelToEntity(ProfileGameModel.fromJson(_row()));

    expect(game.playedAt, DateTime.fromMillisecondsSinceEpoch(1787227200000));
  });

  /// The victim's card says when the money landed: a refund arrives weeks
  /// after a game written off, and the time is what ties the two together.
  test('a refund carries the moment it was paid', () {
    final game = profileGameModelToEntity(
      ProfileGameModel.fromJson({
        ..._row(),
        'fairPlayRefund': 10.5,
        'fairPlayCaseId': 1531,
        'fairPlayRefundPaidAt': 1787400000000,
      }),
    );

    expect(
      game.fairPlayRefundPaidAt,
      DateTime.fromMillisecondsSinceEpoch(1787400000000),
    );
  });
}
