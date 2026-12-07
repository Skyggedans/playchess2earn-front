/// The native half of the analytics sink, selected by a conditional import
/// (`if (dart.library.js_interop)`) the way `core/support/support_chat_bridge.dart`
/// is. An app binary has no Google tag, so every event goes nowhere.
library;

import 'package:playchess2earn/src/core/analytics/analytics.dart';

/// The sink for this platform.
AnalyticsSink createAnalyticsSink() => const _NoSink();

class _NoSink implements AnalyticsSink {
  const _NoSink();

  @override
  void send(AnalyticsEvent event) {}
}
