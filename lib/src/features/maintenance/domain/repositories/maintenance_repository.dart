import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';

abstract interface class MaintenanceRepository {
  /// Whether the platform is down for work.
  ///
  /// Throws like any other call when the platform cannot be reached at all —
  /// which is itself an answer, and the one the caller turns into
  /// [MaintenanceKind.unreachable].
  Future<MaintenanceStatus> status();
}
