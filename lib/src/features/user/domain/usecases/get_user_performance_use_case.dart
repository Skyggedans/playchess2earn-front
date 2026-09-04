import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/performance_repository.dart';

class GetUserPerformanceUseCase {
  const GetUserPerformanceUseCase({required this._repository});

  final PerformanceRepository _repository;

  Future<UserPerformance> call({
    required int userId,
    required PerformancePeriod period,
    CancelToken? cancelToken,
  }) => _repository.getPerformance(
    userId: userId,
    period: period,
    cancelToken: cancelToken,
  );
}
