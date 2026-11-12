import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// How many places a free arena races for: the podium.
const int podiumPlaces = 3;

/// Somebody outside the places, and how far.
class PrizeChaser {
  const PrizeChaser({required this.standing, required this.pointsBehind});

  final TournamentStanding standing;

  /// Points between them and the last place that counts. Zero is level on
  /// points and still behind — the tie-break already went the other way.
  final int pointsBehind;
}

/// Who holds the places that matter, and who is closest to taking one.
class PrizeRace {
  const PrizeRace({
    required this.places,
    required this.leaders,
    required this.lastPaid,
    required this.chasers,
  });

  /// How many places count: the paid ones, or the podium of a free arena.
  final int places;

  /// The top of the table, at most a podium's worth.
  final List<TournamentStanding> leaders;

  /// Who holds the last place that counts, when that is deeper than the
  /// podium — the line the chasers are measured against. Null when it is one
  /// of [leaders] already, or when the field has not filled the places.
  final TournamentStanding? lastPaid;

  /// The two players directly under the line.
  final List<PrizeChaser> chasers;
}

/// Reads the race out of the first page of [standings], which the server has
/// already sorted.
///
/// Null before anybody has scored: a table of zeros in join order is not a
/// race, and naming its "leader" would be naming whoever registered first.
PrizeRace? prizeRaceOf(
  List<TournamentStanding> standings, {
  required int paidPlaces,
}) {
  if (standings.every((it) => it.points == 0)) return null;

  final places = paidPlaces > 0 ? paidPlaces : podiumPlaces;
  final line = standings.length >= places ? standings[places - 1] : null;

  return PrizeRace(
    places: places,
    leaders: standings.take(places.clamp(0, podiumPlaces)).toList(),
    lastPaid: places > podiumPlaces ? line : null,
    chasers: line == null
        ? const []
        : standings
              .skip(places)
              .take(2)
              .map(
                (it) => PrizeChaser(
                  standing: it,
                  pointsBehind: line.points - it.points,
                ),
              )
              .toList(),
  );
}
