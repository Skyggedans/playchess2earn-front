import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/api/performance_api.dart';
import 'package:playchess2earn/src/features/user/data/models/user_performance.dart';
import 'package:playchess2earn/src/features/user/data/repositories/performance_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

/// Records what the repository asked the wire for. The period is an enum on
/// this side and a string on the other, and getting that translation wrong is
/// silent — the server just answers for the wrong window.
class _RecordingPerformanceApi implements PerformanceApi {
  String? period;
  int? userId;
  CancelToken? cancelToken;

  @override
  Future<UserPerformanceModel> getPerformance({
    required int userId,
    required String period,
    CancelToken? cancelToken,
  }) async {
    this.userId = userId;
    this.period = period;
    this.cancelToken = cancelToken;

    return const UserPerformanceModel(
      userId: 42,
      period: 'WEEK',
      windowStart: 1787443200000,
      windowEnd: 1788048000000,
      net: 124.5,
      previousNet: 105,
      games: 42,
      wins: 26,
      losses: 14,
      draws: 2,
      ratingDelta: 38,
      rating: 1263,
      currentWinStreak: 4,
      bestWinStreak: 7,
      chart: [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  group('the performance repository', () {
    test('sends the period as the name the backend parses', () async {
      final api = _RecordingPerformanceApi();

      await PerformanceRepositoryImpl(
        api: api,
      ).getPerformance(userId: 42, period: .month);

      expect(api.period, 'MONTH');
      expect(api.userId, 42);
    });

    test('hands the request the caller token, not one of its own', () async {
      final api = _RecordingPerformanceApi();
      final token = CancelToken();

      await PerformanceRepositoryImpl(
        api: api,
      ).getPerformance(userId: 42, period: .week, cancelToken: token);

      // The token belongs to the request provider, not the repository. Owning
      // it here cancelled every request before it left: nothing watches the
      // repository provider, so autoDispose tore it down — and fired the
      // token's cancel — within the same tick it was built.
      expect(api.cancelToken, same(token));
    });

    test('returns the entity, not the wire model', () async {
      final performance = await PerformanceRepositoryImpl(
        api: _RecordingPerformanceApi(),
      ).getPerformance(userId: 42, period: .week);

      expect(performance.period, PerformancePeriod.week);
      expect(
        performance.windowStart,
        DateTime.fromMillisecondsSinceEpoch(1787443200000),
      );
      expect(performance.net, 124.5);
      expect(performance.netPct, isNull);
    });
  });
}
