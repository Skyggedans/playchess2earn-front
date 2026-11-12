import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_feed.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'arena_feed_controller.g.dart';

/// How many lines the feed keeps. It is a ticker, not a log.
const int _capacity = 12;

/// The arena's feed: what the standings did, newest first.
///
/// Holds the last frame it saw and turns each new one into the lines
/// [arenaEventsBetween] reads off the pair. Nothing is fetched and nothing is
/// stored beyond the page: somebody who opens the arena mid-way starts with an
/// empty feed and sees it fill, which is the truth about what they watched.
@riverpod
class ArenaFeedController extends _$ArenaFeedController {
  TournamentLiveStandings? _last;

  @override
  List<ArenaEvent> build(String tournamentId, int places) {
    _last = null;

    ref.listen(tournamentLiveControllerProvider(tournamentId), (_, next) {
      final frame = next.value;

      if (frame == null) return;

      final last = _last;

      _last = frame;

      if (last == null) return;

      final events = arenaEventsBetween(last, frame, places: places);

      if (events.isEmpty) return;

      state = [...events, ...state].take(_capacity).toList();
    });

    return const [];
  }
}
