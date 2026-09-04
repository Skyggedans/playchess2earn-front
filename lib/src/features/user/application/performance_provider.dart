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
/// It owns no CancelToken. Nothing *watches* this provider — every consumer
/// reads it — so an autoDispose repository is built and disposed within the
/// same tick, and a token cancelled from its `onDispose` would kill the request
/// it was created for before it ever left. The token belongs to the request,
/// which is [userPerformance].
@riverpod
PerformanceRepository performanceRepository(Ref ref) =>
    PerformanceRepositoryImpl(
      api: PerformanceApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
GetUserPerformanceUseCase getUserPerformanceUseCase(Ref ref) =>
    GetUserPerformanceUseCase(
      repository: ref.read(performanceRepositoryProvider),
    );

/// A user's own results over [period].
///
/// The CancelToken lives here, one per (user, period): switching period three
/// times in a second leaves three requests in flight, and the two that lost the
/// race should stop rather than resolve into a panel nobody is looking at.
@riverpod
Future<UserPerformance> userPerformance(
  Ref ref,
  int userId,
  PerformancePeriod period,
) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return ref
      .read(getUserPerformanceUseCaseProvider)
      .call(userId: userId, period: period, cancelToken: cancelToken);
}
