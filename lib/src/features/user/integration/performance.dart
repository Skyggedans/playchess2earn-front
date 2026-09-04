/// A user's own window of results.
///
/// Consumer: the home page's performance block and scoreboard, which read the
/// numbers for the signed-in viewer. It lives in `user` rather than `home`
/// because `user` already owns every other slice of `/user/{id}` — games,
/// ratings, activity — and the profile will want this one too.
library;

export '../application/performance_provider.dart'
    show userPerformanceProvider;
export '../domain/entities/user_performance.dart'
    show PerformanceBucket, UserPerformance;
export '../domain/enums/performance_period.dart' show PerformancePeriod;
