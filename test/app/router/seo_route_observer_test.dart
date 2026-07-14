import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/seo_route_observer.dart';
import 'package:playchess2earn/src/core/seo/seo_meta.dart';

void main() {
  testWidgets('applies resolved meta on each client-side navigation', (
    tester,
  ) async {
    final captured = <SeoMeta>[];

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
        GoRoute(
          path: '/@:nickname',
          builder: (_, _) => const SizedBox.shrink(),
        ),
      ],
    );

    addTearDown(router.dispose);

    final detach = attachSeoMetaUpdates(
      router,
      sink: captured.add,
      originOf: () => 'https://playchess2earn.com',
    );

    addTearDown(detach);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(captured, isNotEmpty);
    expect(captured.last.canonicalUrl, 'https://playchess2earn.com/');

    router.go('/@magnus');
    await tester.pumpAndSettle();

    expect(captured.last.title, contains('magnus'));
    expect(captured.last.canonicalUrl, 'https://playchess2earn.com/@magnus');
    expect(captured.last.ogType, 'profile');
  });

  testWidgets('detach stops further updates', (tester) async {
    final captured = <SeoMeta>[];

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
        GoRoute(
          path: '/@:nickname',
          builder: (_, _) => const SizedBox.shrink(),
        ),
      ],
    );

    addTearDown(router.dispose);

    final detach = attachSeoMetaUpdates(router, sink: captured.add);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    detach();

    final countAfterDetach = captured.length;

    router.go('/@magnus');
    await tester.pumpAndSettle();

    expect(captured.length, countAfterDetach);
  });
}
