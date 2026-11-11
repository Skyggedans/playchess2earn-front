import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';

/// Where the create form's rating slider stops, either way. An offset there
/// means "anyone" on that side — the server's `LobbyRatingBand.OPEN_END`.
const ratingBandOpenEnd = 750;

/// The lowest and highest rating a board seats, null where that side is open.
typedef RatingBand = ({int? lowest, int? highest});

/// The ratings [game] seats (GR-PRES-19): its creator's rating plus the two
/// offsets the creator chose, both ends included.
///
/// Open on a side whose offset sits at the end of the scale, on both for a
/// board that carries no range or no creator rating, and always for a
/// challenge, which names its opponent.
RatingBand ratingBandOf(Game game) {
  final rating = game.creator?.rating;
  final min = game.opponentRatingRangeMin;
  final max = game.opponentRatingRangeMax;

  if (rating == null || game.type == GameType.challenge) {
    return (lowest: null, highest: null);
  }

  return (
    lowest: min == null || min <= -ratingBandOpenEnd ? null : rating + min,
    highest: max == null || max >= ratingBandOpenEnd ? null : rating + max,
  );
}

/// The range [game] takes, written out, when a viewer rated [viewerRating] is
/// outside it — and null when the board is theirs to join.
///
/// A guest has no rating to compare: Join takes them to sign in, and the
/// server answers for the account they sign in with.
String? ratingBandClosedTo(Game game, {required int? viewerRating}) {
  if (viewerRating == null) return null;

  final (:lowest, :highest) = ratingBandOf(game);

  final isBelow = lowest != null && viewerRating < lowest;
  final isAbove = highest != null && viewerRating > highest;

  if (!isBelow && !isAbove) return null;

  return switch ((lowest, highest)) {
    (final low?, final high?) => '$low–$high',
    (final low?, null) => '$low+',
    (null, final high?) => '≤ $high',
    (null, null) => null,
  };
}
