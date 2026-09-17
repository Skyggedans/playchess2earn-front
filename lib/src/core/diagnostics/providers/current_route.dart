import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'current_route.g.dart';

/// The matched pattern of the page on screen — `/game/:id`, never the
/// concrete URL, so a report can say where without saying which.
///
/// Written by the router, which lives in `app/` and may import this; read by
/// the reporter when it stamps a report. Null until the first navigation.
@Riverpod(keepAlive: true)
class CurrentRoute extends _$CurrentRoute {
  @override
  String? build() => null;

  void set(String pattern) => state = pattern;
}
