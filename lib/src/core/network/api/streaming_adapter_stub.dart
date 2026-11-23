import 'package:dio/dio.dart';

/// Off the web Dio's own adapter streams a body as it arrives, so there is
/// nothing to replace it with.
HttpClientAdapter? createStreamingAdapter() => null;
