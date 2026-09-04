import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/user/application/performance_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/performance_repository.dart';

/// Records the token the request was actually given, and whether it was already
/// dead by the time the request ran.
class _RecordingRepository implements PerformanceRepository {
  CancelToken? seen;
  bool? wasCancelledOnArrival;

  @override
  Future<UserPerformance> getPerformance({
    required int userId,
    required PerformancePeriod period,
    CancelToken? cancelToken,
  }) async {
    seen = cancelToken;
    wasCancelledOnArrival = cancelToken?.isCancelled;

    return UserPerformance(
      userId: userId,
      period: period,
      windowStart: DateTime.utc(2026, 8, 17),
      windowEnd: DateTime.utc(2026, 8, 24),
      net: 0,
      previousNet: 0,
      games: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      ratingDelta: 0,
      rating: 1500,
      currentWinStreak: 0,
      bestWinStreak: 0,
      chart: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The repository provider is autoDispose and nothing watches it — every
/// consumer reads it — so it is built and torn down inside one tick. A
/// CancelToken owned there and cancelled from its `onDispose` therefore killed
/// the very request it was created for, before it left: the panel showed a
/// spinner that never resolved and no HTTP request was ever made.
void main() {
  test('the request is not handed an already-cancelled token', () async {
    final repository = _RecordingRepository();

    final container = ProviderContainer(
      overrides: [
        performanceRepositoryProvider.overrideWith((ref) => repository),
      ],
    );

    addTearDown(container.dispose);

    await container.read(userPerformanceProvider(7, .week).future);

    expect(repository.seen, isNotNull);
    expect(repository.wasCancelledOnArrival, isFalse);
  });

  test(
    'dropping the period cancels that window request, not the next',
    () async {
      final repository = _RecordingRepository();

      final container = ProviderContainer(
        overrides: [
          performanceRepositoryProvider.overrideWith((ref) => repository),
        ],
      );

      addTearDown(container.dispose);

      final week = userPerformanceProvider(7, .week);

      await container.read(week.future);

      final weekToken = repository.seen!;

      container.invalidate(week);

      await container.read(userPerformanceProvider(7, .day).future);

      // The abandoned window's request is stopped; the live one is untouched.
      expect(weekToken.isCancelled, isTrue);
      expect(repository.seen!.isCancelled, isFalse);
    },
  );
}
