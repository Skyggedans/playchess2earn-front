import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_schedule_controller.g.dart';

/// Which slice of the calendar the lobby is showing.
enum TournamentScheduleView { day, week, month }

/// How that slice is drawn.
enum TournamentScheduleLayout { list, timeline }

/// The four duration buckets the lobby's Duration dropdown offers.
enum TournamentDurationBand {
  short(null, 30),
  medium(30, 60),
  long(60, 180),
  marathon(180, null);

  const TournamentDurationBand(this.minMins, this.maxMins);

  final int? minMins;
  final int? maxMins;
}

/// Everything the lobby's toolbar and filter row hold, as one value.
class TournamentScheduleState {
  const TournamentScheduleState({
    required this.anchor,
    this.view = TournamentScheduleView.day,
    this.layout = TournamentScheduleLayout.list,
    this.variant,
    this.speed,
    this.source,
    this.prizeModel,
    this.duration,
    this.query,
    this.isJoinedOnly = false,
  });

  /// Any instant inside the window being shown; the window itself is derived.
  final DateTime anchor;
  final TournamentScheduleView view;
  final TournamentScheduleLayout layout;
  final GameVariant? variant;
  final GameSpeedClass? speed;
  final TournamentSource? source;
  final TournamentPrizeModel? prizeModel;
  final TournamentDurationBand? duration;
  final String? query;
  final bool isJoinedOnly;

  TournamentScheduleState copyWith({
    DateTime? anchor,
    TournamentScheduleView? view,
    TournamentScheduleLayout? layout,
    GameVariant? variant,
    GameSpeedClass? speed,
    TournamentSource? source,
    TournamentPrizeModel? prizeModel,
    TournamentDurationBand? duration,
    String? query,
    bool? isJoinedOnly,
    bool clearVariant = false,
    bool clearSpeed = false,
    bool clearSource = false,
    bool clearPrizeModel = false,
    bool clearDuration = false,
    bool clearQuery = false,
  }) => TournamentScheduleState(
    anchor: anchor ?? this.anchor,
    view: view ?? this.view,
    layout: layout ?? this.layout,
    variant: clearVariant ? null : variant ?? this.variant,
    speed: clearSpeed ? null : speed ?? this.speed,
    source: clearSource ? null : source ?? this.source,
    prizeModel: clearPrizeModel ? null : prizeModel ?? this.prizeModel,
    duration: clearDuration ? null : duration ?? this.duration,
    query: clearQuery ? null : query ?? this.query,
    isJoinedOnly: isJoinedOnly ?? this.isJoinedOnly,
  );

  /// Start of the window, in the device's own timezone.
  ///
  /// The client resolves the boundary because only it knows the timezone — the
  /// server is sent absolute instants and does no calendar arithmetic at all.
  DateTime get from {
    final local = anchor.toLocal();

    return switch (view) {
      .day => DateTime(local.year, local.month, local.day),
      .week => DateTime(
        local.year,
        local.month,
        local.day,
      ).subtract(Duration(days: local.weekday - 1)),
      .month => DateTime(local.year, local.month),
    };
  }

  DateTime get to => switch (view) {
    .day => from.add(const Duration(days: 1)),
    .week => from.add(const Duration(days: 7)),
    .month => DateTime(from.year, from.month + 1),
  };

  /// How far a prev/next tap moves the anchor.
  DateTime shifted(int steps) {
    final local = anchor.toLocal();

    return switch (view) {
      .day => local.add(Duration(days: steps)),
      .week => local.add(Duration(days: 7 * steps)),
      .month => DateTime(local.year, local.month + steps, 1),
    };
  }

  /// The lobby's state as the repository's filter.
  TournamentScheduleFilter toFilter() => TournamentScheduleFilter(
    from: from,
    to: to,
    variant: variant,
    speed: speed,
    source: source,
    prizeModel: prizeModel,
    minDurationMins: duration?.minMins,
    maxDurationMins: duration?.maxMins,
    query: query,
    isJoinedOnly: isJoinedOnly,
  );
}

/// The lobby's toolbar and filter row.
///
/// Holds only what the user chose; the window and the query are derived, so
/// there is one place that decides what "this week" means.
@riverpod
class TournamentScheduleController extends _$TournamentScheduleController {
  @override
  TournamentScheduleState build() =>
      TournamentScheduleState(anchor: DateTime.now());

  /// Month has no list form — a calendar is the layout — so switching to it
  /// also switches the layout, and switching away restores the list.
  void setView(TournamentScheduleView view) => state = state.copyWith(
    view: view,
    layout: view == .month ? .timeline : .list,
  );

  void setLayout(TournamentScheduleLayout layout) =>
      state = state.copyWith(layout: layout);

  void step(int steps) => state = state.copyWith(anchor: state.shifted(steps));

  /// Drops from the month calendar into one day.
  ///
  /// A month cell shows counts, not events — the individual tournaments live in
  /// the day view, so tapping a cell has to take you there rather than trying
  /// to expand in place.
  void openDay(DateTime date) => state = state.copyWith(
    anchor: date,
    view: TournamentScheduleView.day,
    layout: TournamentScheduleLayout.list,
  );

  void today() => state = state.copyWith(anchor: DateTime.now());

  void setVariant(GameVariant? variant) =>
      state = state.copyWith(variant: variant, clearVariant: variant == null);

  void setSpeed(GameSpeedClass? speed) =>
      state = state.copyWith(speed: speed, clearSpeed: speed == null);

  void setSource(TournamentSource? source) =>
      state = state.copyWith(source: source, clearSource: source == null);

  void setPrizeModel(TournamentPrizeModel? model) =>
      state = state.copyWith(prizeModel: model, clearPrizeModel: model == null);

  void setDuration(TournamentDurationBand? band) =>
      state = state.copyWith(duration: band, clearDuration: band == null);

  void setQuery(String? query) {
    final trimmed = query?.trim();

    state = state.copyWith(
      query: trimmed,
      clearQuery: trimmed == null || trimmed.isEmpty,
    );
  }

  void setJoinedOnly({required bool isJoinedOnly}) =>
      state = state.copyWith(isJoinedOnly: isJoinedOnly);
}
