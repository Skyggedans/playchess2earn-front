import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/current_route_observer.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/current_route.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
    GoRoute(
      path: '/reset-password/:token',
      builder: (_, _) => const SizedBox.shrink(),
    ),
    ShellRoute(
      builder: (_, _, child) => child,
      routes: [
        GoRoute(path: '/game/:id', builder: (_, _) => const SizedBox.shrink()),
      ],
    ),
  ],
);

void main() {
  testWidgets('reports the matched pattern, never the concrete location', (
    tester,
  ) async {
    final seen = <String>[];
    final router = _router();

    addTearDown(router.dispose);
    addTearDown(attachCurrentRouteUpdates(router, seen.add));

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(seen.last, '/');

    router.go('/reset-password/s3cr3t-token');
    await tester.pumpAndSettle();

    expect(seen.last, '/reset-password/:token');
    expect(seen.join(), isNot(contains('s3cr3t')));
  });

  testWidgets('a route inside a shell reports its full pattern', (
    tester,
  ) async {
    final seen = <String>[];
    final router = _router();

    addTearDown(router.dispose);
    addTearDown(attachCurrentRouteUpdates(router, seen.add));

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.go('/game/9je9uqI5');
    await tester.pumpAndSettle();

    expect(seen.last, '/game/:id');
  });

  testWidgets('detach stops further updates', (tester) async {
    final seen = <String>[];
    final router = _router();

    addTearDown(router.dispose);

    final detach = attachCurrentRouteUpdates(router, seen.add);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    detach();

    final countAfterDetach = seen.length;

    router.go('/game/9je9uqI5');
    await tester.pumpAndSettle();

    expect(seen.length, countAfterDetach);
  });

  /// The delegate notifies from inside `Router.didChangeDependencies` on the
  /// first frame — while the tree is building — and riverpod (in debug) throws
  /// at a provider written then. Routed through `FlutterError.onError`, that
  /// would be a FLUTTER report about the reporter itself on every start.
  testWidgets('writing the route provider on the first frame is not an error', (
    tester,
  ) async {
    final container = ProviderContainer();
    final router = _router();

    addTearDown(container.dispose);
    addTearDown(router.dispose);
    addTearDown(
      attachCurrentRouteUpdates(
        router,
        (pattern) => container.read(currentRouteProvider.notifier).set(pattern),
      ),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(container.read(currentRouteProvider), '/');

    router.go('/game/9je9uqI5');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(container.read(currentRouteProvider), '/game/:id');
  });
}
