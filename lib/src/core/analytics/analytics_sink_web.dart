import 'dart:js_interop';

import 'package:playchess2earn/src/core/analytics/analytics.dart';

/// The sink for this platform: the page's `gtag`, which `web/index.html`
/// defines only on playinchess.com and www. The test-money site, a local run
/// and a dev build have none, so their events go nowhere.
AnalyticsSink createAnalyticsSink() => const _GtagSink();

@JS('gtag')
external JSFunction? get _gtag;

class _GtagSink implements AnalyticsSink {
  const _GtagSink();

  @override
  void send(AnalyticsEvent event) {
    final gtag = _gtag;

    if (gtag == null) return;

    gtag.callAsFunction(
      null,
      'event'.toJS,
      event.name.toJS,
      event.params.jsify(),
    );
  }
}
