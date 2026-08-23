import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournaments_adapter.g.dart';

/// How many rows the quiet-hours panel shows.
const _scheduleRows = 4;

/// How far ahead it looks. A day is enough to always have something to say
/// without promising an event nobody will wait up for.
const _scheduleWindow = Duration(hours: 24);

/// Ask for more than we show: the schedule query matches on overlap, so events
/// already under way come back too and are filtered out below.
const _fetchSize = 12;

/// The next few public tournaments, for the Watch hub's quiet hours.
@riverpod
Future<List<TournamentCard>> nextTournaments(Ref ref) async {
  final anchor = DateTime.now().toUtc();

  // Rounded to the hour on purpose. The filter is a value type and keys the
  // provider, so a `now()` to the millisecond would mint a new provider on
  // every rebuild and refetch forever.
  final from = DateTime.utc(anchor.year, anchor.month, anchor.day, anchor.hour);

  final page = await ref.watch(
    tournamentScheduleProvider(
      TournamentScheduleFilter(
        from: from,
        to: from.add(_scheduleWindow),
        size: _fetchSize,
      ),
    ).future,
  );

  return page.items
      .where((t) => t.startsAt.isAfter(t.serverNow))
      .take(_scheduleRows)
      .toList();
}
