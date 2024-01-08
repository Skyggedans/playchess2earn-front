import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/router/router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker_flutter/talker_flutter.dart';

part 'router_provider.g.dart';

@riverpod
GoRouter router(RouterRef ref) {
  final routerKey = GlobalKey<NavigatorState>(debugLabel: 'routerKey');
  final talker = ref.watch(talkerProvider);

  final router = GoRouter(
    navigatorKey: routerKey,
    initialLocation: const HomeRoute().location,
    // debugLogDiagnostics: true,
    routes: $appRoutes,
    observers: [
      TalkerRouteObserver(talker),
    ],
  );

  ref.onDispose(router.dispose);

  return router;
}
