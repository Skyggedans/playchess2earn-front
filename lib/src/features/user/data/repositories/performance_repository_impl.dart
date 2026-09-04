import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/api/performance_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_performance_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/performance_repository.dart';

class PerformanceRepositoryImpl implements PerformanceRepository {
  PerformanceRepositoryImpl({required this._api});

  final PerformanceApi _api;

  @override
  Future<UserPerformance> getPerformance({
    required int userId,
    required PerformancePeriod period,
    CancelToken? cancelToken,
  }) async {
    final model = await _api.getPerformance(
      userId: userId,
      period: period.query,
      cancelToken: cancelToken,
    );

    return userPerformanceModelToEntity(model);
  }
}
