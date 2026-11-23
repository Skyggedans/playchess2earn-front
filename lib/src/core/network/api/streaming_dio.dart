import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/streaming_adapter_stub.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/network/api/streaming_adapter_web.dart';

/// [source] as a client whose `ResponseType.stream` bodies arrive as the
/// server writes them.
///
/// Off the web that is [source] itself: the IO adapter already streams. On the
/// web it is not — `dio_web_adapter` reads every body through an
/// `XMLHttpRequest` with `responseType = 'arraybuffer'` and hands the stream
/// over only on `load`, so a coach answer written over half a minute would
/// appear all at once at the end of it (EG-795). There the copy swaps in an
/// adapter built on `fetch`, whose body is a `ReadableStream`, and keeps
/// everything else of [source]: its options and its interceptors, the token
/// and the outage watch among them.
Dio streamingDio(Dio source) {
  final adapter = createStreamingAdapter();

  if (adapter == null) return source;

  return Dio(source.options.copyWith())
    ..httpClientAdapter = adapter
    // The source's list already holds Dio's default content-type one.
    ..interceptors.clear(keepImplyContentTypeInterceptor: false)
    ..interceptors.addAll(source.interceptors);
}
