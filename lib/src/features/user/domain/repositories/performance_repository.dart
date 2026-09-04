import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

abstract class PerformanceRepository {
  /// A user's own results over [period].
  Future<UserPerformance> getPerformance({
    required int userId,
    required PerformancePeriod period,
  });
}
