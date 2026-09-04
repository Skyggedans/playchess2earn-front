import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/api/performance_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_performance_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/performance_repository.dart';

class PerformanceRepositoryImpl implements PerformanceRepository {
  PerformanceRepositoryImpl({required this._api, this._cancelToken});

  final PerformanceApi _api;
  final CancelToken? _cancelToken;

  @override
  Future<UserPerformance> getPerformance({
    required int userId,
    required PerformancePeriod period,
  }) async {
    final model = await _api.getPerformance(
      userId: userId,
      period: period.query,
      cancelToken: _cancelToken,
    );

    return userPerformanceModelToEntity(model);
  }
}
