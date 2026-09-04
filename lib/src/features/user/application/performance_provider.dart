import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/performance_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/performance_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/performance_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_user_performance_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'performance_provider.g.dart';

/// `/user/{id}/performance` is authenticated — a net-profit curve is not the
/// public statistic a rating is — so this uses the authorized Dio.
///
/// The token is owned here and cancelled with the provider: switching period
/// three times in a second leaves three requests in flight, and the two that
/// lost the race should not still be writing.
@riverpod
PerformanceRepository performanceRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return PerformanceRepositoryImpl(
    api: PerformanceApi(
      ref.read(authorizedDioProvider),
      baseUrl: AppConfig.baseurl,
    ),
    cancelToken: cancelToken,
  );
}

@riverpod
GetUserPerformanceUseCase getUserPerformanceUseCase(Ref ref) =>
    GetUserPerformanceUseCase(
      repository: ref.read(performanceRepositoryProvider),
    );

/// A user's own results over [period].
@riverpod
Future<UserPerformance> userPerformance(
  Ref ref,
  int userId,
  PerformancePeriod period,
) => ref
    .read(getUserPerformanceUseCaseProvider)
    .call(userId: userId, period: period);
