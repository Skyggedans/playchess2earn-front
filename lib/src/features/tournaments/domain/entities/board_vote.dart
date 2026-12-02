import 'package:freezed_annotation/freezed_annotation.dart';

part 'board_vote.freezed.dart';

/// A side somebody watching a board thinks will take the game.
enum BoardVotePick {
  white('WHITE'),
  draw('DRAW'),
  black('BLACK');

  const BoardVotePick(this.wire);

  /// The name the server's `BoardVotePick` goes by.
  final String wire;
}

/// How the crowd has picked on one board, and the viewer's own pick.
///
/// A board nobody has voted on is simply missing from the server's answer, so
/// the zero tally is the default rather than a special case.
@Freezed(fromJson: false, toJson: false)
abstract class BoardVoteTally with _$BoardVoteTally {
  const factory BoardVoteTally({
    required String gameId,
    @Default(0) int white,
    @Default(0) int draw,
    @Default(0) int black,

    /// What the viewer picked; null for no pick, for a guest, and on every
    /// frame of the topic, which is nobody's in particular.
    BoardVotePick? mine,
  }) = _BoardVoteTally;

  const BoardVoteTally._();

  int get total => white + draw + black;

  int countOf(BoardVotePick pick) => switch (pick) {
    .white => white,
    .draw => draw,
    .black => black,
  };

  /// [pick]'s share of the votes as a whole percentage; 0 with no votes.
  int percentOf(BoardVotePick pick) =>
      total == 0 ? 0 : (countOf(pick) * 100 / total).round();
}
