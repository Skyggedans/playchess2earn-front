import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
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
    // Any URL that matches no route (e.g. an unknown multi-segment path) lands
    // on the global not-found page. Single-segment unknowns instead match the
    // `/:id` game route and 404 at data-load, which GamePage funnels here too.
    onException: (context, state, router) =>
        router.go(const NotFoundRoute().location),
  );

  ref.onDispose(router.dispose);

  return router;
}
