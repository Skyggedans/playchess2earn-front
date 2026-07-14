import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/app/router/seo_route_observer.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker_flutter/talker_flutter.dart';

part 'router.g.dart';

/// Routes that require a signed-in user. Own profile (`/@me`) and settings are
/// private; other users' public profiles (`/@nickname`) stay open.
bool _requiresAuth(String location) =>
    location == '/@me' ||
    location.startsWith('/@me/') ||
    location == '/settings' ||
    location.startsWith('/settings/');

@riverpod
GoRouter router(Ref ref) {
  final talker = ref.watch(talkerProvider);

  // Re-run the redirect whenever the signed-in user changes, so a session that
  // is revoked mid-view (or cleared on a persistent 401) drops the user off any
  // protected page immediately, without needing a reload.
  final authRefresh = ValueNotifier<int>(0);

  ref.listen(currentUserProvider, (_, _) => authRefresh.value++);
  ref.onDispose(authRefresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: const HomeRoute().location,
    routes: $appRoutes,
    observers: [TalkerRouteObserver(talker)],
    refreshListenable: authRefresh,
    redirect: (context, state) {
      if (!_requiresAuth(state.matchedLocation)) return null;

      final auth = ref.read(currentUserProvider);

      // Auth still resolving on startup — let the page render; this redirect
      // re-runs via [authRefresh] once the session state settles.
      if (auth.isLoading) return null;

      if (auth.value != null) return null;

      // Signed out on a protected route → the full-bleed sign-in page, carrying
      // the requested location so we can return there after login.
      return SignInRoute(from: state.matchedLocation).location;
    },
    // Any URL that matches no route (e.g. an unknown multi-segment path) lands
    // on the global not-found page. Single-segment unknowns instead match the
    // `/:id` game route and 404 at data-load, which GamePage funnels here too.
    onException: (context, state, router) =>
        router.go(const NotFoundRoute().location),
  );

  // Keep the document head (title/meta/canonical) in sync with the active
  // route on web, for JS-executing crawlers and correct browser titles during
  // client-side navigation. Inert off the web.
  final detachSeoMeta = attachSeoMetaUpdates(router);

  ref.onDispose(detachSeoMeta);
  ref.onDispose(router.dispose);

  return router;
}
