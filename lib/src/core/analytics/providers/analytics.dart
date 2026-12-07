import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/analytics_sink.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/analytics/analytics_sink_web.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics.g.dart';

/// Where the app's product events go (EG-871). A test overrides it with a
/// recording sink.
@Riverpod(keepAlive: true)
AnalyticsSink analyticsSink(Ref ref) => createAnalyticsSink();

@Riverpod(keepAlive: true)
Analytics analytics(Ref ref) => Analytics(ref.watch(analyticsSinkProvider));
