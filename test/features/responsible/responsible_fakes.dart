import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

/// One `PUT /limits`, as the repository boundary receives it.
typedef LimitCall = ({ResponsibleLimitField field, double? capUsd});

/// Stubs only the repository boundary, so the real use cases and the real
/// notifier both still run — a miswiring in either shows up here just as
/// surely as one in the widget.
class FakeResponsibleRepository implements ResponsibleRepository {
  FakeResponsibleRepository({ResponsibleState? initial})
    : _state = initial ?? defaultState();

  ResponsibleState _state;

  final List<LimitCall> limitCalls = [];
  final List<ResponsibleLimitField> cancelCalls = [];
  final List<int?> realityCheckCalls = [];
  final List<({ResponsibleBreakKind kind, int? days, int? months})> breakCalls =
      [];

  var reopenCalls = 0;

  /// Set to make the next write throw instead of recording.
  Object? failNext;

  /// What the next write answers with. Null keeps the current state.
  ResponsibleState? nextState;

  static ResponsibleState defaultState() => ResponsibleState(
    limits: [
      const ResponsibleLimit(
        field: .depositDaily,
        usedUsd: 0,
        options: [100, 250, 500, 1000, 2500, null],
      ),
      const ResponsibleLimit(
        field: .depositWeekly,
        usedUsd: 0,
        options: [250, 500, 1500, 2500, 5000, null],
      ),
      const ResponsibleLimit(
        field: .depositMonthly,
        usedUsd: 0,
        options: [1000, 2500, 4000, 10000, null],
      ),
      const ResponsibleLimit(
        field: .stakePerGame,
        options: [5, 10, 25, 50, 100, 250, null],
      ),
      const ResponsibleLimit(
        field: .lossDaily,
        usedUsd: 0,
        options: [25, 50, 100, 250, null],
      ),
      const ResponsibleLimit(
        field: .lossWeekly,
        usedUsd: 0,
        options: [100, 200, 500, 1000, null],
      ),
    ],
    realityCheckMinutes: 60,
    realityCheckOptions: const [30, 60, 120],
    timeoutDays: const [1, 7, 30],
    selfExclusionMonths: const [6, 12],
  );

  ResponsibleState _answer() {
    final failure = failNext;

    if (failure != null) {
      failNext = null;
      throw failure;
    }

    final next = nextState;

    if (next != null) {
      nextState = null;
      _state = next;
    }

    return _state;
  }

  @override
  Future<ResponsibleState> state() async => _state;

  @override
  Future<ResponsibleState> setLimit({
    required ResponsibleLimitField field,
    required double? capUsd,
  }) async {
    limitCalls.add((field: field, capUsd: capUsd));

    return _answer();
  }

  @override
  Future<ResponsibleState> cancelPendingRaise(
    ResponsibleLimitField field,
  ) async {
    cancelCalls.add(field);

    return _answer();
  }

  @override
  Future<ResponsibleState> setRealityCheckMinutes(int? minutes) async {
    realityCheckCalls.add(minutes);

    return _answer();
  }

  @override
  Future<ResponsibleState> startBreak({
    required ResponsibleBreakKind kind,
    int? days,
    int? months,
  }) async {
    breakCalls.add((kind: kind, days: days, months: months));

    return _answer();
  }

  @override
  Future<ResponsibleState> requestReopen() async {
    reopenCalls++;

    return _answer();
  }

  @override
  Future<ResponsibleSessionPulse> sessionPulse(DateTime since) async =>
      ResponsibleSessionPulse(since: since, moneyGames: 0, netResultUsd: 0);
}
