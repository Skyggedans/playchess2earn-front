import 'package:playchess2earn/src/core/analytics/analytics.dart';

/// An analytics sink that keeps every event it was handed (EG-871).
class RecordingAnalyticsSink implements AnalyticsSink {
  final events = <AnalyticsEvent>[];

  Iterable<String> get names => events.map((event) => event.name);

  @override
  void send(AnalyticsEvent event) => events.add(event);
}

/// Analytics that goes nowhere, for a test that builds a use case by hand.
Analytics silentAnalytics() => Analytics(RecordingAnalyticsSink());
