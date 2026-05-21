import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/core/router/router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker_flutter/talker_flutter.dart';

part 'router.g.dart';

@riverpod
GoRouter router(Ref ref) {
  final talker = ref.watch(talkerProvider);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: const HomeRoute().location,
    routes: $appRoutes,
    observers: [TalkerRouteObserver(talker)],
  );

  ref.onDispose(router.dispose);

  return router;
}
