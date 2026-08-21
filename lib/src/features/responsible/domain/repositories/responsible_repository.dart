import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

/// Every write answers with the whole state, so the screen can never hold a
/// limit and a break that came from two different moments.
abstract interface class ResponsibleRepository {
  Future<ResponsibleState> state();

  /// [capUsd] null means "No limit", which is the loosest setting there is —
  /// so moving to it waits 24 hours like any other raise.
  Future<ResponsibleState> setLimit({
    required ResponsibleLimitField field,
    required double? capUsd,
  });

  Future<ResponsibleState> cancelPendingRaise(ResponsibleLimitField field);

  /// [minutes] null turns the reminder off.
  Future<ResponsibleState> setRealityCheckMinutes(int? minutes);

  /// [days] for a timeout, [months] for a self-exclusion; null months on a
  /// self-exclusion means permanent.
  Future<ResponsibleState> startBreak({
    required ResponsibleBreakKind kind,
    int? days,
    int? months,
  });

  Future<ResponsibleState> requestReopen();

  Future<ResponsibleSessionPulse> sessionPulse(DateTime since);
}
