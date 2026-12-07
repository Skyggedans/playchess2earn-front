import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/current_route_observer.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/app/router/seo_route_observer.dart';
import 'package:playchess2earn/src/app/router/support_bubble_observer.dart';
import 'package:playchess2earn/src/app/router/telegram_back_button.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/current_route.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker_flutter/talker_flutter.dart';

part 'router.g.dart';

/// Routes that require a signed-in user. Own profile (`/@me`), onboarding and
/// settings are private; other users' public profiles (`/@nickname`) stay open.
bool _requiresAuth(String location) =>
    location == '/@me' ||
    location.startsWith('/@me/') ||
    location == const OnboardingRoute().location ||
    location == '/kickstarter/creators/me' ||
    location == '/settings' ||
    location.startsWith('/settings/') ||
    // A puzzle session is owned by a user. The hub itself is open: signed out
    // it is a showcase in the normal shell (EG-881), so a menu click does not
    // swap the whole header for the full-bleed sign-in.
    location.startsWith('/puzzles/') ||
    // Somebody else's inbox is not a thing there is a signed-out view of.
    location == const NotificationsRoute().location ||
    location == const MessagesRoute().location ||
    location.startsWith('/messages/') ||
    // A brand's own workspace. Its public half lives at /sponsor/{slug} and
    // stays reachable signed out; everything under /brand is the team's.
    location == '/brand' ||
    location.startsWith('/brand/') ||
    // The platform's own review queue. Who may read it is the page's call and
    // the server's; signed out there is nothing to ask.
    location == '/admin' ||
    location.startsWith('/admin/');

/// Auth / full-bleed flow pages the onboarding gate must never interrupt, so a
/// mid-onboarding user can still confirm an e-mail, reset a password or sign out.
/// Mirrors `RootShellRouteData._isFullBleed` in routes.dart.
bool _isAuthFlowLocation(String location) =>
    location == const WelcomeRoute().location ||
    location == const SignInRoute().location ||
    location == const SignUpRoute().location ||
    location == const ForgotPasswordRoute().location ||
    // Readable by anyone, including a signed-in player who has not finished
    // onboarding — it is where the wall's own link points.
    location == const EligibleJurisdictionsRoute().location ||
    // The same for the two documents the sign-up form asks them to accept.
    location == const TermsRoute().location ||
    location == const PrivacyRoute().location ||
    location.startsWith('/reset-password/') ||
    location.startsWith('/emailconfirm/');

/// Profile tabs that were merged into another, by the tab that took them over.
///
/// The Balance tab became part of the Wallet tab (EG-813). Its address is kept
/// working because it was shipped: bookmarks, old notifications and the links
/// people pasted all still carry `/@me/balance`.
const _retiredProfileTabs = {'balance': 'wallet'};

/// Where a profile tab that no longer exists now lives — `/@me/balance` to
/// `/@me/wallet`, `/@zoe/balance` to `/@zoe/wallet` — with the query [uri]
/// carried, or null for every other address.
String? _retiredTabForward(String location, String? uri) {
  final segments = Uri.parse(location).pathSegments;

  if (segments.length != 2 || !segments.first.startsWith('@')) return null;

  final successor = _retiredProfileTabs[segments.last];

  if (successor == null) return null;

  final query = uri == null ? '' : Uri.parse(uri).query;
  final path = '/${segments.first}/$successor';

  return query.isEmpty ? path : '$path?$query';
}

/// The pages that move money, none of which the Telegram Mini App may reach
/// (EG-849): the wallet modals and tab, identity verification (which exists to
/// unlock a withdrawal), the cash-paying promotions, and the sponsor and brand
/// pages whose missions pay and whose campaigns are bought.
bool _isMoneyLocation(String location) {
  final segments = Uri.parse(location).pathSegments;

  if (segments.isEmpty) return false;

  final first = segments.first;

  return first == 'wallet' ||
      first == 'promotions' ||
      first == 'brand' ||
      first == 'sponsors' ||
      first == 'sponsor' ||
      // The Kickstarter creator program pays creators (EG-875); the landing
      // at `/kickstarter` itself carries no money and stays open.
      (first == 'kickstarter' &&
          segments.length > 1 &&
          segments[1] == 'creators') ||
      location == const VerificationRoute().location ||
      (segments.length == 2 &&
          first == '@me' &&
          (segments.last == 'wallet' || segments.last == 'balance'));
}

/// The pure redirect decision, factored out of [router] so it can be unit
/// tested without building a [GoRouter]. Returns the location to redirect to,
/// or null to stay put.
///
/// [isLoading] is the session still resolving on cold start — we never redirect
/// then (the page renders and the redirect re-runs once auth settles), which is
/// what keeps cold starts and SEO crawls from spinner-blocking.
///
/// [location] is the path the guard decides on; [uri] is the whole address
/// with its query, and is what sign-in remembers to return to. Without it a
/// choice carried in the query (`/brand?package=series`) would be lost on the
/// way through sign-in.
@visibleForTesting
String? resolveRedirect({
  required String location,
  required bool isLoading,
  required bool isSignedIn,
  required bool needsOnboarding,
  String? uri,
  bool isTelegramMiniApp = false,
}) {
  // Inside the Telegram Mini App the product is free play only (EG-849), so a
  // page that moves money is never shown there — not even while auth settles.
  if (isTelegramMiniApp && _isMoneyLocation(location)) {
    return const HomeRoute().location;
  }

  // A retired address forwards whatever the session is: it names no page of
  // its own, so where it leads does not wait for auth to settle.
  final forwarded = _retiredTabForward(location, uri);

  if (forwarded != null) return forwarded;

  if (isLoading) return null;

  // Onboarding gate. A signed-in user who hasn't finished the wizard is funneled
  // to it from any ordinary page (so it can't be deep-linked past); one who has
  // finished never sits on it. The auth/full-bleed pages are exempt so e-mail
  // confirmation, password reset and sign-out still work mid-onboarding.
  final onboarding = const OnboardingRoute().location;

  // Skipped inside the Telegram Mini App: the account is named after the
  // Telegram username already, and opening it should reach a board, not a
  // wizard whose money step has nothing to offer there.
  if (isSignedIn && !isTelegramMiniApp && !_isAuthFlowLocation(location)) {
    if (needsOnboarding && location != onboarding) {
      return onboarding;
    }

    if (!needsOnboarding && location == onboarding) {
      return const HomeRoute().location;
    }
  }

  // The lobby (`/`) is the front door for everybody, guests included, and the
  // landing (`/welcome`) is the "about the project" page anybody may read —
  // neither redirects. They used to bounce a guest from the lobby to the
  // landing and a member back, which left a guest no way into the lobby at
  // all: even the logo points at `/`.
  if (!_requiresAuth(location)) return null;

  if (isSignedIn) return null;

  // Signed out on a protected route → the full-bleed sign-in page, carrying the
  // requested location so we can return there after login.
  return SignInRoute(from: uri ?? location).location;
}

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
      final auth = ref.read(currentUserProvider);
      final user = auth.value;

      return resolveRedirect(
        location: state.matchedLocation,
        uri: state.uri.toString(),
        isLoading: auth.isLoading,
        isSignedIn: user != null,
        needsOnboarding: user != null && user.onboardingCompletedAt == null,
        isTelegramMiniApp: ref.read(isTelegramMiniAppProvider),
      );
    },
    // Any URL that matches no route (e.g. an unknown multi-segment path) renders
    // the global not-found page. Single-segment unknowns instead match the
    // `/:id` game route and 404 at data-load, which GamePage funnels here too.
    //
    // `errorBuilder`, not `onException` + `go('/404')`: the address bar keeps the
    // URL that was actually asked for. Rewriting it took away the only copy of
    // the typo somebody might want to correct, and it is what the three gates
    // already refuse to do for the same reason. It also puts the 404 at the
    // requested path rather than moving every dead link to one address, which is
    // what a crawler expects to find.
    //
    // Wrapped in the shell composition so the not-found page is not the one page
    // in the app that renders with no gates in front of it.
    errorBuilder: (context, state) => RootShellRouteData.wrapGates(
      state.uri.path,
      state.fullPath,
      const NotFoundPage(),
    ),
  );

  // Keep the document head (title/meta/canonical) in sync with the active
  // route on web, for JS-executing crawlers and correct browser titles during
  // client-side navigation. Inert off the web.
  final detachSeoMeta = attachSeoMetaUpdates(router);

  // Where the user is, for the client error reporter. Resolved on each
  // change rather than captured: the notifier is what the container holds
  // at that moment. Detached on dispose, so a change delivered late never
  // reaches for a ref that is gone.
  final detachCurrentRoute = attachCurrentRouteUpdates(
    router,
    (pattern) => ref.read(currentRouteProvider.notifier).set(pattern),
  );

  // The floating chat button: shown on the landing, the lobby, the wallet and
  // the settings, hidden in play (EG-788). Inert off the web.
  final detachSupportBubble = attachSupportBubbleUpdates(
    router,
    ref.read(supportChatBridgeProvider).setBubbleVisible,
  );

  // Telegram's own header back button, inside the Mini App (EG-849), where
  // there is no browser back. Inert anywhere else.
  final detachTelegramBackButton = ref.read(isTelegramMiniAppProvider)
      ? attachTelegramBackButton(router)
      : () {};

  ref.onDispose(detachSeoMeta);
  ref.onDispose(detachTelegramBackButton);
  ref.onDispose(detachCurrentRoute);
  ref.onDispose(detachSupportBubble);
  ref.onDispose(router.dispose);

  return router;
}
