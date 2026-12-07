import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/data/api/tournaments_api.dart';
import 'package:playchess2earn/src/features/tournaments/data/datasources/tournament_realtime_datasource.dart';
import 'package:playchess2earn/src/features/tournaments/data/datasources/tournament_topics.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/data/repositories/tournament_reactions_repository_impl.dart';
import 'package:playchess2earn/src/features/tournaments/data/repositories/tournament_votes_repository_impl.dart';
import 'package:playchess2earn/src/features/tournaments/data/repositories/tournaments_repository_impl.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_reactions_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/tournament_live_merge.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/cancel_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/cast_board_vote_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/clear_tournament_reminder_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/create_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_board_votes_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_calendar_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_config_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_eligibility_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_reach_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_schedule_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_standings_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/join_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/leave_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/pause_tournament_entry_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/resolve_tournament_code_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/resume_tournament_entry_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/send_arena_reaction_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/set_tournament_reminder_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournaments_provider.g.dart';

/// Anything that changes a registration or spends money carries the JWT.
@riverpod
TournamentsRepository tournamentsRepository(Ref ref) =>
    TournamentsRepositoryImpl(
      api: TournamentsApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

/// The reads are public, so the lobby renders for a guest and a shared
/// tournament link lands for one. The plain dio sends no token and the
/// endpoints permit that; the viewer-specific fields simply come back empty.
@riverpod
TournamentsRepository publicTournamentsRepository(Ref ref) =>
    TournamentsRepositoryImpl(
      api: TournamentsApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    );

/// Reads go through the authorized repository when there is a session, so the
/// "I joined" crown and the viewer's own standings row come back filled in;
/// otherwise through the plain one, which never triggers a token refresh for a
/// guest browsing the lobby.
@riverpod
TournamentsRepository readableTournamentsRepository(Ref ref) {
  final hasSession = ref.watch(sessionAccessTokenProvider) != null;

  return hasSession
      ? ref.watch(tournamentsRepositoryProvider)
      : ref.watch(publicTournamentsRepositoryProvider);
}

@riverpod
GetTournamentScheduleUseCase getTournamentScheduleUseCase(Ref ref) =>
    GetTournamentScheduleUseCase(
      repository: ref.watch(readableTournamentsRepositoryProvider),
    );

@riverpod
GetTournamentConfigUseCase getTournamentConfigUseCase(Ref ref) =>
    GetTournamentConfigUseCase(
      repository: ref.watch(readableTournamentsRepositoryProvider),
    );

@riverpod
GetTournamentReachUseCase getTournamentReachUseCase(Ref ref) =>
    GetTournamentReachUseCase(
      repository: ref.watch(readableTournamentsRepositoryProvider),
    );

@riverpod
GetTournamentCalendarUseCase getTournamentCalendarUseCase(Ref ref) =>
    GetTournamentCalendarUseCase(
      repository: ref.watch(readableTournamentsRepositoryProvider),
    );

@riverpod
GetTournamentUseCase getTournamentUseCase(Ref ref) => GetTournamentUseCase(
  repository: ref.watch(readableTournamentsRepositoryProvider),
);

@riverpod
GetTournamentStandingsUseCase getTournamentStandingsUseCase(Ref ref) =>
    GetTournamentStandingsUseCase(
      repository: ref.watch(readableTournamentsRepositoryProvider),
    );

@riverpod
GetTournamentEligibilityUseCase getTournamentEligibilityUseCase(Ref ref) =>
    GetTournamentEligibilityUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
ResolveTournamentCodeUseCase resolveTournamentCodeUseCase(Ref ref) =>
    ResolveTournamentCodeUseCase(
      repository: ref.read(publicTournamentsRepositoryProvider),
    );

@riverpod
CreateTournamentUseCase createTournamentUseCase(Ref ref) =>
    CreateTournamentUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
JoinTournamentUseCase joinTournamentUseCase(Ref ref) => JoinTournamentUseCase(
  repository: ref.read(tournamentsRepositoryProvider),
  analytics: ref.read(analyticsProvider),
);

@riverpod
SetTournamentReminderUseCase setTournamentReminderUseCase(Ref ref) =>
    SetTournamentReminderUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
ClearTournamentReminderUseCase clearTournamentReminderUseCase(Ref ref) =>
    ClearTournamentReminderUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
LeaveTournamentUseCase leaveTournamentUseCase(Ref ref) =>
    LeaveTournamentUseCase(repository: ref.read(tournamentsRepositoryProvider));

@riverpod
PauseTournamentEntryUseCase pauseTournamentEntryUseCase(Ref ref) =>
    PauseTournamentEntryUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
ResumeTournamentEntryUseCase resumeTournamentEntryUseCase(Ref ref) =>
    ResumeTournamentEntryUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

@riverpod
CancelTournamentUseCase cancelTournamentUseCase(Ref ref) =>
    CancelTournamentUseCase(
      repository: ref.read(tournamentsRepositoryProvider),
    );

/// The live scoreboard for one tournament.
///
/// A public channel: authorized when signed in — the STOMP connection is the
/// same one that carries the player's own channel, and the backend derives
/// presence from it — and anonymous for a guest, who has no authorized socket
/// and would otherwise watch a frozen scoreboard (EG-826).
@riverpod
TournamentRealtimeDataSource tournamentRealtime(Ref ref, String tournamentId) =>
    TournamentRealtimeDataSource(
      ref.watch(
        publicStompChannelProvider(TournamentTopics.arena(tournamentId)),
      ),
    );

/// The signed-in player's own arena channel.
///
/// `/topic/user/{id}/...` is guarded server-side so only its owner may
/// subscribe — which is what lets the pairing, the rank and the payout travel
/// off the public scoreboard.
@riverpod
TournamentUserRealtimeDataSource tournamentUserRealtime(Ref ref, int userId) =>
    TournamentUserRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider(TournamentTopics.user(userId))),
    );

/// What the people watching [tournamentId] are reacting with, one at a time.
///
/// A name this build does not know is dropped rather than drawn as something
/// else. The stream is not replayed: a reaction is of the moment, and somebody
/// who opens the page a second later did not see it.
@riverpod
Stream<ArenaReactionArrival> arenaReactions(Ref ref, String tournamentId) =>
    TournamentReactionsRealtimeDataSource(
          ref.watch(
            publicStompChannelProvider(
              TournamentTopics.reactions(tournamentId),
            ),
          ),
        )
        .watchKinds()
        .map(ArenaReaction.tryParse)
        .where((it) => it != null)
        .cast<ArenaReaction>()
        .map(ArenaReactionArrival.new);

@riverpod
TournamentReactionsRepository tournamentReactionsRepository(Ref ref) =>
    TournamentReactionsRepositoryImpl(
      api: TournamentsApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
SendArenaReactionUseCase sendArenaReactionUseCase(Ref ref) =>
    SendArenaReactionUseCase(
      repository: ref.watch(tournamentReactionsRepositoryProvider),
    );

/// Where a pick is cast: it needs an account to count it against.
@riverpod
TournamentVotesRepository tournamentVotesRepository(Ref ref) =>
    TournamentVotesRepositoryImpl(
      api: TournamentsApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

/// The tallies are public, so a guest reads them without a token.
@riverpod
TournamentVotesRepository publicTournamentVotesRepository(Ref ref) =>
    TournamentVotesRepositoryImpl(
      api: TournamentsApi(ref.watch(dioProvider), baseUrl: AppConfig.baseurl),
    );

/// Read with the token when there is a session, so each board comes back with
/// the viewer's own pick; without one for a guest.
@riverpod
GetBoardVotesUseCase getBoardVotesUseCase(Ref ref) {
  final hasSession = ref.watch(sessionAccessTokenProvider) != null;

  return GetBoardVotesUseCase(
    repository: hasSession
        ? ref.watch(tournamentVotesRepositoryProvider)
        : ref.watch(publicTournamentVotesRepositoryProvider),
  );
}

@riverpod
CastBoardVoteUseCase castBoardVoteUseCase(Ref ref) => CastBoardVoteUseCase(
  repository: ref.watch(tournamentVotesRepositoryProvider),
);

/// The crowd's counts on the boards of [tournamentId], as they move.
@riverpod
TournamentVotesRealtimeDataSource tournamentVotesRealtime(
  Ref ref,
  String tournamentId,
) => TournamentVotesRealtimeDataSource(
  ref.watch(publicStompChannelProvider(TournamentTopics.votes(tournamentId))),
);

/// One board's counts after every vote counted on it — counts only, never a
/// pick: the topic is everybody's.
@riverpod
Stream<BoardVoteTally> boardVoteCounts(Ref ref, String tournamentId) => ref
    .watch(tournamentVotesRealtimeProvider(tournamentId))
    .watchTallies()
    .map(boardVoteTallyModelToEntity);

/// "Who wins?" on every board of [tournamentId], by game id.
///
/// A board missing from the map has no votes yet. The counts follow the
/// topic; the viewer's own pick comes only from the REST answers and survives
/// every frame.
@riverpod
class TournamentBoardVotesNotifier extends _$TournamentBoardVotesNotifier {
  @override
  Future<Map<String, BoardVoteTally>> build(String tournamentId) async {
    // Before the await, as everywhere in this file: a listener attached after
    // the round trip may land on a ref the closed page already disposed.
    ref.listen(boardVoteCountsProvider(tournamentId), (_, next) {
      final frame = next.value;
      final current = state.value;

      if (frame == null || current == null) return;

      state = AsyncData({
        ...current,
        frame.gameId: frame.copyWith(mine: current[frame.gameId]?.mine),
      });
    });

    final tallies = await ref
        .watch(getBoardVotesUseCaseProvider)
        .call(tournamentId);

    return {for (final tally in tallies) tally.gameId: tally};
  }

  /// Casts [pick] on [gameId], showing it at once; the server's answer then
  /// replaces the guess, and a refusal — the board just ended, or the viewer
  /// plays on it — puts the question back.
  Future<void> cast(String gameId, BoardVotePick pick) async {
    final current = state.value;

    if (current == null) return;

    final before = current[gameId] ?? BoardVoteTally(gameId: gameId);

    if (before.mine != null) return;

    final guess = switch (pick) {
      .white => before.copyWith(white: before.white + 1, mine: pick),
      .draw => before.copyWith(draw: before.draw + 1, mine: pick),
      .black => before.copyWith(black: before.black + 1, mine: pick),
    };

    state = AsyncData({...current, gameId: guess});

    try {
      final answer = await ref
          .read(castBoardVoteUseCaseProvider)
          .call(tournamentId: tournamentId, gameId: gameId, pick: pick);

      if (!ref.mounted) return;

      state = AsyncData({...?state.value, gameId: answer});
    } catch (_) {
      if (!ref.mounted) return;

      // A frame off the topic may have replaced the guess meanwhile; its
      // counts are the server's, so only the pick is taken back.
      final now = state.value?[gameId];

      state = AsyncData({
        ...?state.value,
        gameId: now == null || now == guess ? before : now.copyWith(mine: null),
      });
    }
  }
}

/// One page of the schedule for a fully-resolved filter.
///
/// Keyed on the filter, so switching Day → Week or toggling a dropdown is a new
/// provider rather than a mutation — the previous window stays cached while the
/// next one loads, which is what stops the list flashing empty on every tap.
@riverpod
Future<TournamentPage> tournamentSchedule(
  Ref ref,
  TournamentScheduleFilter filter,
) => ref.watch(getTournamentScheduleUseCaseProvider).call(filter);

/// The first tournament starting after [after], if there is one.
///
/// What an empty window points at: the schedule has nothing to show, but the
/// lobby can still say when the next thing is instead of only apologising. The
/// horizon is deliberately wide — an empty day usually means the next event is
/// tomorrow, but an empty month means it is much further out.
@riverpod
Future<TournamentCard?> nextTournament(Ref ref, DateTime after) async {
  final page = await ref
      .watch(getTournamentScheduleUseCaseProvider)
      .call(
        TournamentScheduleFilter(
          from: after,
          to: after.add(const Duration(days: 90)),
          size: 1,
        ),
      );

  return page.items.firstOrNull;
}

/// Where to go from a tournament that is over: the first event still ahead or
/// still being played, other than [tournamentId] itself.
///
/// The schedule answers with whatever overlaps the window, which includes the
/// tournament on screen when it was cancelled before its end, and events that
/// have just finished — so a handful are asked for and [upNextOf] chooses.
@riverpod
Future<TournamentCard?> upNextTournament(Ref ref, String tournamentId) async {
  final now = DateTime.now();

  final page = await ref
      .watch(getTournamentScheduleUseCaseProvider)
      .call(
        TournamentScheduleFilter(
          from: now,
          to: now.add(const Duration(days: 90)),
          size: 6,
        ),
      );

  return upNextOf(page.items, excludingId: tournamentId);
}

/// The first of [items] that is not [excludingId] and has not ended.
TournamentCard? upNextOf(
  List<TournamentCard> items, {
  required String excludingId,
}) =>
    items.where((card) => card.id != excludingId && !card.hasEnded).firstOrNull;

@riverpod
Future<List<TournamentDay>> tournamentCalendar(
  Ref ref,
  DateTime from,
  DateTime to,
) => ref.watch(getTournamentCalendarUseCaseProvider).call(from: from, to: to);

/// The tournament on screen, kept current by the arena's own broadcast.
///
/// A REST snapshot alone froze the page at the moment it loaded: the countdown,
/// the field size and the pool meter all showed the numbers from page open, and
/// a tournament never visibly ended while somebody was watching it. The frame
/// already carried every one of those figures — nothing consumed them.
///
/// The class name is load-bearing. `riverpod_generator` strips a `Notifier`
/// suffix, so this generates `tournamentProvider` and every reader and every
/// `ref.invalidate` keeps working. Renaming the class renames the provider.
///
/// Deliberately not `keepAlive`: the family is keyed by tournament, and keeping
/// it alive would hold a socket subscription open for every arena ever opened.
@riverpod
class TournamentNotifier extends _$TournamentNotifier {
  @override
  Future<Tournament> build(String tournamentId) async {
    // Registered before the await, not after. A listener attached once the REST
    // round trip has returned is attached to a `ref` that may already have been
    // disposed — the page can be closed inside that window.
    ref.listen(tournamentLiveControllerProvider(tournamentId), (_, next) {
      final frame = next.value;
      final current = state.value;

      if (frame == null || current == null) return;

      final merged = mergeTournamentLive(current, frame);

      // The frame carries the count but not the rows of an arena that has not
      // started, so somebody else registering or leaving refetches the list
      // the count is printed over.
      if (merged.playerCount != current.playerCount) {
        ref.invalidate(tournamentStandingsProvider(tournamentId, 0));
      }

      state = AsyncData(merged);
    });

    // The viewer's own channel carries what the public one may not — their
    // rank, and what they were paid. Watched rather than read once, so signing
    // in on an open page starts listening instead of needing a reload.
    final viewerId = ref.watch(currentUserProvider).value?.id;

    if (viewerId != null) {
      ref.listen(tournamentUserEventsProvider(viewerId), (_, next) {
        final event = next.value;
        final current = state.value;

        if (event == null || current == null) return;

        state = AsyncData(mergeTournamentMe(current, event));
      });
    }

    final snapshot = await ref
        .watch(getTournamentUseCaseProvider)
        .call(tournamentId);

    // A frame that landed while the snapshot was in flight found `state.value`
    // still null above and was dropped. This picks it up, so the first paint is
    // already current rather than current-as-of-the-request.
    final pending = ref
        .read(tournamentLiveControllerProvider(tournamentId))
        .value;

    return pending == null ? snapshot : mergeTournamentLive(snapshot, pending);
  }
}

@riverpod
Future<TournamentStandingsPage> tournamentStandings(
  Ref ref,
  String tournamentId,
  int page, {
  String? query,
}) => ref
    .watch(getTournamentStandingsUseCaseProvider)
    .call(tournamentId: tournamentId, page: page, query: query);

/// Who has earned the most across the schedule. Public.
@riverpod
Future<List<TournamentLeaderRow>> tournamentLeaderboard(
  Ref ref,
  GameSpeedClass? speed,
) => ref
    .watch(readableTournamentsRepositoryProvider)
    .getLeaderboard(speed: speed);

/// What a sponsored tournament is reaching. Public, and read only where the
/// panel is drawn — an unsponsored arena never asks.
@riverpod
Future<TournamentReach> tournamentReach(Ref ref, String tournamentId) =>
    ref.watch(getTournamentReachUseCaseProvider).call(tournamentId);

/// The server-owned terms of creating a tournament.
///
/// `keepAlive` because it is configuration: it does not change while the wizard
/// is open, and re-reading it on every step would be a request per tap.
@Riverpod(keepAlive: true)
Future<TournamentConfig> tournamentConfig(Ref ref) =>
    ref.watch(getTournamentConfigUseCaseProvider).call();

/// The signed-in player's own tournament record.
@riverpod
Future<TournamentRecord> tournamentRecord(Ref ref) =>
    ref.watch(tournamentsRepositoryProvider).getRecord();

/// The boards the arena has in play.
///
/// Refreshed off the standings frame rather than over a channel of its own: a
/// board list changes when a pairing opens or closes, and a score change *is*
/// that event, so a second realtime channel would only be another thing to keep
/// in step. Until now nothing acted on that — the list was fetched once when the
/// page opened and never again, which the chat rail's board channels turn from
/// a stale panel into a channel pointing at a finished game.
///
/// Throttled, because the two rates are nothing alike: a busy arena publishes
/// standings every few seconds, while its top boards turn over in minutes, and
/// every refresh here is a REST call.
@riverpod
Future<List<TournamentBoard>> tournamentBoards(Ref ref, String tournamentId) {
  // Seeded at the epoch, not at now: seeding it to the build time made the
  // throttle swallow the first frame of every page open, which is exactly the
  // frame that says what changed while the page was loading.
  var refreshedAt = DateTime.fromMillisecondsSinceEpoch(0);

  ref.listen(tournamentLiveControllerProvider(tournamentId), (_, _) {
    final now = DateTime.now();

    if (now.difference(refreshedAt) < _boardsRefreshInterval) return;

    refreshedAt = now;
    ref.invalidateSelf();
  });

  return ref
      .watch(readableTournamentsRepositoryProvider)
      .getBoards(tournamentId);
}

/// Which board each player is sitting at, if any.
///
/// Derived rather than built inline because two blocks on the same screen need
/// it at once — the pairing banner and the Following card — and building a
/// fresh map in each of them rebuilds it on every frame of a live arena. Same
/// reasoning as `tournamentChatRoom`.
///
/// `/boards` returns only unfinished boards, so a hit here means "at a board
/// right now": nothing has to remember to remove anyone.
@riverpod
Map<int, TournamentBoard> tournamentBoardByUser(Ref ref, String tournamentId) {
  final boards = ref.watch(tournamentBoardsProvider(tournamentId)).value;

  return {
    for (final board in boards ?? const <TournamentBoard>[]) ...{
      board.white.userId: board,
      board.black.userId: board,
    },
  };
}

const _boardsRefreshInterval = Duration(seconds: 15);

/// The "Who can play" verdict.
///
/// Only meaningful for a signed-in viewer — a guest is asked to sign in before
/// the question of eligibility arises at all.
@riverpod
Future<TournamentEligibility> tournamentEligibility(
  Ref ref,
  String tournamentId,
) => ref.read(getTournamentEligibilityUseCaseProvider).call(tournamentId);
