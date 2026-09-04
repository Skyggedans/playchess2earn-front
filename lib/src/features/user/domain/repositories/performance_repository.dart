import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

abstract class PerformanceRepository {
  /// A user's own results over [period].
  ///
  /// [cancelToken] belongs to the caller, not to this repository: it has to
  /// outlive a transient repository instance and die with the request it
  /// belongs to, which is the provider for one (user, period) pair.
  Future<UserPerformance> getPerformance({
    required int userId,
    required PerformancePeriod period,
    CancelToken? cancelToken,
  });
}
