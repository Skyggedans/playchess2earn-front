import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/app/router/pages/dialog_page.dart';
import 'package:playchess2earn/src/app/router/widgets/deferred_page.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/admin/integration/pages.dart'
    deferred as admin_pages;
import 'package:playchess2earn/src/features/auth/integration/pages.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart'
    deferred as content_pages;
import 'package:playchess2earn/src/features/game/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/home/integration/pages.dart';
import 'package:playchess2earn/src/features/kickstarter/integration/pages.dart'
    deferred as kickstarter_pages;
import 'package:playchess2earn/src/features/kyc/integration/pages.dart';
import 'package:playchess2earn/src/features/landing/integration/pages.dart';
import 'package:playchess2earn/src/features/legal/integration/pages.dart'
    deferred as legal_pages;
import 'package:playchess2earn/src/features/maintenance/integration/pages.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/integration/pages.dart';
import 'package:playchess2earn/src/features/messages/integration/pages.dart';
import 'package:playchess2earn/src/features/notifications/integration/pages.dart';
import 'package:playchess2earn/src/features/onboarding/integration/pages.dart';
import 'package:playchess2earn/src/features/players/integration/pages.dart';
import 'package:playchess2earn/src/features/promotions/integration/pages.dart';
import 'package:playchess2earn/src/features/puzzles/integration/pages.dart';
import 'package:playchess2earn/src/features/settings/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/pages.dart';
import 'package:playchess2earn/src/features/tournaments/integration/pages.dart';
import 'package:playchess2earn/src/features/user/integration/pages.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';
import 'package:playchess2earn/src/features/wallet/integration/pages.dart';
import 'package:playchess2earn/src/features/watch/integration/pages.dart';

part 'routes.g.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> shellNavigatorKey = GlobalKey<NavigatorState>();

@TypedShellRoute<RootShellRouteData>(
  routes: [
    TypedGoRoute<HomeRoute>(path: '/'),
    // Auth pages live in the shell so they keep their match priority over the
    // catch-all `/:id` game route below, but the shell builder renders them
    // full-bleed (no app bar) — see [RootShellRouteData.builder].
    TypedGoRoute<SignInRoute>(path: '/signin'),
    TypedGoRoute<SignUpRoute>(path: '/signup'),
    TypedGoRoute<ForgotPasswordRoute>(path: '/forgot-password'),
    TypedGoRoute<ResetPasswordRoute>(path: '/reset-password/:token'),
    TypedGoRoute<WalletDepositRoute>(path: '/wallet/deposit'),
    TypedGoRoute<WalletWithdrawRoute>(path: '/wallet/withdraw'),
    TypedGoRoute<WalletWithdrawStatusRoute>(path: '/wallet/withdraw/:id'),
    TypedGoRoute<WalletHistoryRoute>(path: '/wallet/history'),
    // Post-signup onboarding wizard. Full-bleed (its own chrome) and gated by the
    // router so a signed-in user who hasn't completed it lands here once.
    TypedGoRoute<OnboardingRoute>(path: '/onboarding'),
    // Declared before the catch-all `/:id` so the literal segment wins the
    // match and `/404` resolves to the not-found page rather than a game lookup.
    TypedGoRoute<NotFoundRoute>(path: '/404'),
    // Profile routes, also before `/:id`: `/@me` for the signed-in user and
    // `/@<nickname>` for anyone else. `/@me` precedes the param route so the
    // literal wins.
    TypedGoRoute<MyProfileRoute>(path: '/@me'),
    TypedGoRoute<MyProfileTabRoute>(path: '/@me/:tab'),
    TypedGoRoute<UserProfileRoute>(path: '/@:nickname'),
    TypedGoRoute<UserProfileTabRoute>(path: '/@:nickname/:tab'),
    // Invite landing. Two segments, so it never reaches the catch-all `/:id`;
    // grouped with the other literals for readability rather than necessity.
    TypedGoRoute<JoinRoute>(path: '/join/:code'),
    // Promo landing (guests-only front door) and the public Watch hub. Both are
    // literal single segments, declared before the catch-all `/:id` so they win
    // the match rather than resolving as game ids.
    TypedGoRoute<WelcomeRoute>(path: '/welcome'),
    TypedGoRoute<WatchRoute>(path: '/watch'),
    // Literal `/players` before the catch-all `/:id` so it wins the match.
    TypedGoRoute<PlayersRoute>(path: '/players'),
    // A shareable front door for the invite programme. Also literal, so also
    // before `/:id`.
    TypedGoRoute<ReferralsRoute>(path: '/referrals'),
    // The notification centre, on compact windows where the header bell's
    // dropdown does not fit. Literal, so it must precede the catch-all `/:id`.
    TypedGoRoute<NotificationsRoute>(path: '/notifications'),
    // Direct messages. `/messages` is a literal single segment and must precede
    // the catch-all `/:id`; the thread route is two segments and could sit
    // anywhere, but is kept beside it so the pair reads together.
    TypedGoRoute<MessagesRoute>(path: '/messages'),
    TypedGoRoute<ConversationRoute>(path: '/messages/:conversationId'),
    // Literal single segment before the catch-all `/:id` so it wins the match.
    // Reached from the auth pages' legal footnote and from the geo wall's own
    // "see the list" link — and reachable from BEHIND the wall, because
    // refusing someone service and then hiding the reason is worse than
    // refusing them.
    TypedGoRoute<EligibleJurisdictionsRoute>(path: '/eligible-jurisdictions'),
    // The two legal documents, for the same reasons and in the same place:
    // literal single segments before the catch-all `/:id`, linked from the
    // auth pages, and readable from behind every wall — what somebody agreed
    // to, and what we hold about them, is not something to refuse them.
    TypedGoRoute<TermsRoute>(path: '/terms'),
    TypedGoRoute<PrivacyRoute>(path: '/privacy'),
    // The pre-game screen (searching → opponent found → stake escrowed). Also a
    // literal single segment, so it must precede the catch-all `/:id`, which
    // would otherwise resolve it as a game id.
    TypedGoRoute<PlayRoute>(path: '/play'),
    // Literal `/puzzles` before the catch-all `/:id` so it wins the match.
    // `/puzzles/:sessionId` is two segments and could sit anywhere, but is kept
    // adjacent so the pair reads together.
    TypedGoRoute<PuzzlesRoute>(path: '/puzzles'),
    TypedGoRoute<PuzzleSessionRoute>(path: '/puzzles/:sessionId'),
    // Literal `/tournaments` before the catch-all `/:id` so it wins the match.
    // `/tournament/:id` and `/t/:code` are two segments and could sit anywhere,
    // but are kept adjacent so the trio reads together.
    TypedGoRoute<TournamentsRoute>(path: '/tournaments'),
    TypedGoRoute<TournamentInviteRoute>(path: '/t/:code'),
    // Literal `/settings` before the catch-all `/:id` so it wins the match.
    // `/settings/:section` selects a section (bare `/settings` shows Profile).
    TypedGoRoute<SettingsRoute>(path: '/settings'),
    // Before `/settings/:section`, for the same reason `/settings` is before
    // `/:id`: verification is its own screen, not a section of the settings
    // page, and the catch-all would swallow it.
    TypedGoRoute<VerificationRoute>(path: '/settings/verification'),
    TypedGoRoute<SettingsSectionRoute>(path: '/settings/:section'),
    // The fair-play appeal screen. A literal single segment, so it must precede
    // the catch-all `/:id`, which would otherwise resolve it as a game id.
    TypedGoRoute<AppealRoute>(path: '/appeal'),
    // The fair-play explainer. A literal single segment, so it must precede
    // the catch-all `/:id` for the same reason [AppealRoute] does.
    TypedGoRoute<FairPlayRoute>(path: '/fair-play'),
    // The public brand directory. A literal single segment, so it must precede
    // the catch-all `/:id` for the same reason [AppealRoute] does.
    TypedGoRoute<SponsorsRoute>(path: '/sponsors'),
    // The footers' reading pages. Literal single segments, so they must
    // precede the catch-all `/:id`; the post route is two segments and could
    // sit anywhere, but is kept beside the list so the pair reads together.
    TypedGoRoute<VariantsGuideRoute>(path: '/variants'),
    TypedGoRoute<CareersRoute>(path: '/careers'),
    TypedGoRoute<ContactRoute>(path: '/contact'),
    TypedGoRoute<BlogRoute>(path: '/blog'),
    TypedGoRoute<BlogPostRoute>(path: '/blog/:slug'),
    // The brand's own workspace. Also a literal single segment, so it must
    // precede the catch-all below.
    TypedGoRoute<BrandsRoute>(path: '/brand'),
    // The promotions list (EG-815). A literal single segment, so it must
    // precede the catch-all below; one campaign is two segments and is kept
    // beside it so the pair reads together.
    TypedGoRoute<PromotionsRoute>(path: '/promotions'),
    TypedGoRoute<PromotionRoute>(path: '/promotions/:campaignId'),
    // The PlayInChess Board's Kickstarter landing (EG-876). A literal single
    // segment, so it must precede the catch-all `/:id`.
    TypedGoRoute<KickstarterLandingRoute>(path: '/kickstarter'),
    // The Kickstarter creator program (EG-875). Two and three segments, so
    // none of them can be read as a game id by the catch-all `/:id`.
    TypedGoRoute<CreatorsProgramRoute>(path: '/kickstarter/creators'),
    TypedGoRoute<CreatorTermsRoute>(path: '/kickstarter/creators/terms'),
    TypedGoRoute<CreatorDashboardRoute>(path: '/kickstarter/creators/me'),
    TypedGoRoute<BackersWallRoute>(path: '/kickstarter/backers'),
    TypedGoRoute<GameRoute>(path: '/:id'),
    TypedGoRoute<EmailConfirmRoute>(path: '/emailconfirm/:token'),
    TypedGoRoute<TournamentRoute>(path: '/tournament/:id'),
    // Two segments, so it cannot collide with the game catch-all above.
    TypedGoRoute<SponsorRoute>(path: '/sponsor/:slug'),
    TypedGoRoute<BrandRoute>(path: '/brand/:slug'),
    TypedGoRoute<BrandLaunchRoute>(path: '/brand/:slug/launch'),
    TypedGoRoute<BrandCampaignRoute>(
      path: '/brand/:slug/campaigns/:campaignId',
    ),
    // The platform reviewers' queue. Two segments, so it cannot collide with
    // the game catch-all above.
    TypedGoRoute<AdminSponsorsRoute>(path: '/admin/sponsors'),
    TypedGoRoute<AdminTestMoneyRoute>(path: '/admin/test-money'),
    // The campaign editor (EG-815). `new` before `:campaignId`, so the
    // literal wins the match rather than reading as an id.
    TypedGoRoute<AdminPromotionsRoute>(path: '/admin/promotions'),
    TypedGoRoute<AdminKickstarterRoute>(path: '/admin/kickstarter'),
    TypedGoRoute<AdminPromotionNewRoute>(path: '/admin/promotions/new'),
    TypedGoRoute<AdminPromotionEditRoute>(
      path: '/admin/promotions/:campaignId',
    ),
    // Granting and revoking ADMIN and MODERATOR (EG-827).
    TypedGoRoute<AdminUsersRoute>(path: '/admin/users'),
    // The identity review queue (EG-844).
    TypedGoRoute<AdminKycRoute>(path: '/admin/kyc'),
  ],
)
class RootShellRouteData extends ShellRouteData {
  const RootShellRouteData();

  static final GlobalKey<NavigatorState> $navigatorKey = shellNavigatorKey;

  /// The auth flow renders full-bleed (its own [AuthScaffold], no app bar), so
  /// the shell hands these routes the bare navigator instead of wrapping them in
  /// [MainScaffold]. They stay registered as shell children only to win the
  /// match against the catch-all `/:id` game route.
  static bool _isFullBleed(String location) =>
      location == '/welcome' ||
      location == '/eligible-jurisdictions' ||
      location == '/terms' ||
      location == '/privacy' ||
      location == '/kickstarter/creators/terms' ||
      location == '/signin' ||
      location == '/signup' ||
      location == '/forgot-password' ||
      location == '/onboarding' ||
      // The appeal screen, for two reasons that pull the same way. [LockGate]
      // replaces every non-full-bleed route with [LockoutPage], so a locked
      // player could never reach the appeal at all if it were not listed here —
      // the one action the lockout screen offers would be the one page the
      // lockout screen swallows. And it must stay reachable AFTER the lock is
      // lifted: somebody who WON their appeal has no lock left, and still has
      // to be able to read the decision that gave them their account back.
      // It brings its own chrome ([LockoutShell]) either way.
      location == '/appeal' ||
      location.startsWith('/reset-password/') ||
      location.startsWith('/emailconfirm/');

  /// Route patterns whose page pins a bottom bar of its own.
  ///
  /// The game page's Game/Chat strip is drawn deliberately identical to
  /// [MainTabBar] — two of them make one wall of matching chrome on the most
  /// important screen in the product, costing the board the height and offering
  /// two navigations where one is wanted. Not [_isFullBleed]: this page wants
  /// the app bar (it carries the balance), the drawer, the gradient and the
  /// refund toast. It declines exactly one thing.
  ///
  /// Matched on the route PATTERN rather than the location, because `/:id` is
  /// the catch-all declared after fifteen literal routes — any hand-rolled "one
  /// segment and not a reserved word" predicate would have to be kept in step
  /// with all of them by hand, and would rot the first time one was added.
  @visibleForTesting
  static bool hasOwnBottomBar(String? fullPath) => fullPath == '/:id';

  /// Wraps the shell [navigator]. Full-bleed routes skip [MainScaffold], but
  /// still get a transparent [Material] ancestor: during a home→auth transition
  /// the outgoing page (with its create-game inputs) animates inside this bare
  /// navigator, and a `TextField` with no ancestor `Material` throws "No Material
  /// widget found". The transparent wrapper adds no visual — the auth pages
  /// bring their own [Scaffold].
  @visibleForTesting
  static Widget wrapShellChild(
    String location,
    String? fullPath,
    Widget navigator,
  ) => _isFullBleed(location)
      ? Material(type: MaterialType.transparency, child: navigator)
      : MainScaffold(
          hasOwnBottomBar: hasOwnBottomBar(fullPath),
          child: navigator,
        );

  @override
  Widget builder(BuildContext context, GoRouterState state, Widget navigator) =>
      wrapGates(state.uri.path, state.fullPath, navigator);

  /// The three gates and the app chrome, in the order that decides which wins.
  ///
  /// Factored out of [builder] for two reasons. The ORDER becomes testable —
  /// everything below is covered by a gate's own test, but nothing was asserting
  /// the gates are mounted at all, so a regression deleting a line here would
  /// have passed the whole suite while quietly removing a wall. And the router's
  /// `errorBuilder` needs exactly this composition: a page rendered outside the
  /// shell would otherwise be the one page in the app with no walls in front
  /// of it.
  static Widget wrapGates(
    String location,
    String? fullPath,
    Widget navigator,
  ) => MaintenanceGate(
    location: location,
    child: GeoGate(
      location: location,
      child: LockGate(
        location: location,
        fullPath: fullPath,
        navigator: navigator,
      ),
    ),
  );
}

/// Replaces the whole app with [MaintenancePage] while the platform is down.
///
/// Outermost of the three gates. A jurisdiction wall and a Tribunal lock are
/// both statements about a working product; this one is the product not being
/// there, and it outranks anything the app might otherwise have to say.
///
/// The URL is left alone, exactly as [GeoGate] and [LockGate] leave it: Back
/// keeps working, and the address the player was on is still the address they
/// return to when the platform comes back.
///
/// **Fails CLOSED, and that is a deliberate inversion of [GeoGate].** The geo
/// wall is documented as failing open so a backend hiccup can never hide a
/// working product, and that is right for a policy question the client is
/// merely relaying. This is not that question. Here the trade runs the other
/// way: an app that spins forever against a platform that is plainly gone is
/// worse than a wall shown a few seconds too eagerly, and it never explains
/// itself. So the wall goes up on evidence — the server saying so, or four
/// requests in a row producing no answer at all — and comes down again the
/// moment one request succeeds.
@visibleForTesting
class MaintenanceGate extends ConsumerWidget {
  const MaintenanceGate({
    super.key,
    required this._location,
    required this._child,
  });

  final String _location;
  final Widget _child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signal = ref.watch(maintenanceSignalProvider);
    // The startup answer, for a session that BEGINS inside a maintenance window
    // — otherwise the wall would wait for four requests to fail first.
    final declared = ref.watch(maintenanceStatusProvider).value;

    final kind = switch (signal.kind) {
      MaintenanceKind.none when declared?.enabled ?? false =>
        MaintenanceKind.scheduled,
      final other => other,
    };

    if (kind == MaintenanceKind.none || _isMaintenanceExempt(_location)) {
      return _child;
    }

    return MaintenancePage(kind: kind, status: signal.status ?? declared);
  }
}

/// What stays reachable behind the maintenance wall.
///
/// Empty, and deliberately still here. Both neighbouring gates carry an
/// allowlist, and the rule they follow — leave reachable whatever the BACKEND
/// leaves open — has an unambiguous answer for an outage: nothing, because the
/// backend is not answering anything. A page kept "reachable" here would be a
/// page of spinners. The hook exists so the next exemption has an obvious home
/// and a stated rule, rather than being wedged into the gate's condition.
bool _isMaintenanceExempt(String location) => false;

/// Replaces the whole app with [GeoBlockPage] for a visitor whose region we do
/// not serve.
///
/// Sits OUTSIDE [LockGate]: the jurisdictional statement is the outermost thing
/// the app says, and it applies to signed-out visitors too. A locked *and*
/// blocked player is a real case, and its answer falls out of the exemptions
/// below rather than out of the nesting — `/@me` and `/settings` are geo-exempt,
/// and [LockGate] is what renders there.
///
/// The URL is left alone, for the same reasons [LockGate] gives: browser Back
/// keeps working, and there is no second allowlist to drift from the auth
/// guard's `_requiresAuth`.
///
/// **Fails open.** `.value` makes both "still resolving" and "the request
/// failed" read as allowed, so a 500 or a timeout on `/geo/status` can never
/// wall off the product. Getting that backwards would take the whole app down on
/// a backend hiccup.
@visibleForTesting
class GeoGate extends ConsumerWidget {
  const GeoGate({super.key, required this._location, required this._child});

  final String _location;
  final Widget _child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(geoStatusProvider).value;
    final decision = status?.decision ?? GeoDecision.allowed;

    if (decision == GeoDecision.allowed || _isGeoExempt(_location)) {
      return _child;
    }

    // A free-play region sees the wall once, with the "Play for free" way past
    // it. Once taken, the app runs in free-play mode and this stops appearing.
    if (decision == GeoDecision.freePlayOnly &&
        ref.watch(geoNoticeAckProvider).value == true) {
      return _child;
    }

    return GeoBlockPage(status: status!);
  }
}

/// Deliberately wider than [RootShellRouteData._isFullBleed].
///
/// The rule: whatever the BACKEND leaves open to a blocked visitor, this must
/// leave reachable — otherwise the wall becomes a freeze. Withdrawals are not
/// geo-blocked server-side, so the wallet must not be walled off here.
bool _isGeoExempt(String location) =>
    RootShellRouteData._isFullBleed(location) ||
    // Public spectating costs nothing and stakes nothing.
    location == '/watch' ||
    // Your own profile and settings — where the balance and the withdraw
    // controls live.
    location == '/@me' ||
    location.startsWith('/@me/') ||
    location == '/settings' ||
    location.startsWith('/settings/');

/// Replaces the whole app shell with [LockoutPage] while the signed-in account
/// is under a Tribunal lock. Sits above [MainScaffold], so a locked player gets
/// no app bar, no nav, and — crucially — no page body mounted underneath
/// fetching data they may not see.
///
/// Lives in this file, not the user feature, because it must consult the
/// library-private [RootShellRouteData._isFullBleed]: the auth flow keeps its
/// own chrome, so a locked player can still sign out, confirm an e-mail and
/// reset a password. A gate outside this library cannot see that and would
/// swallow `/emailconfirm/<token>` links.
///
/// The URL is left alone: this is not a redirect, so browser Back still works
/// and there is no second "which routes are lock-covered" allowlist to keep in
/// sync with the auth guard's `_requiresAuth`.
///
/// Reads the VIEWER's session, never the profile being viewed: a visitor looking
/// at a locked player's profile is unaffected and sees the ordinary page.
///
/// Three routes pass under a lock, each for what the lockout itself offers. The
/// withdrawal form (and a request's progress), and the wallet history, open as
/// dialogs OVER the lockout — unless the lock is a BAN, which closes both
/// (EG-782) — "a lock never traps what's yours" has to be a button, not a
/// sentence. A game's own page renders in the ordinary shell, so the case's
/// "Replay →" has somewhere to go: it shows a board and seats nobody. And the
/// identity check (`/settings/verification`) renders in the shell too: a locked
/// player may withdraw at any time, so they may also pass the check a larger
/// withdrawal needs. Every other settings page stays behind the lockout.
///
/// Cosmetic only. The authority is the backend, which 423s gameplay regardless.
@visibleForTesting
class LockGate extends ConsumerWidget {
  const LockGate({
    super.key,
    required this._location,
    required this._navigator,
    this._fullPath,
  });

  final String _location;
  final String? _fullPath;
  final Widget _navigator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `.value` is null while the session resolves on cold start, so the shell
    // renders first and this rebuilds once it settles — the same trade the auth
    // redirect makes (`if (auth.isLoading) return null`). Gating on isLoading
    // instead would spinner-block every route on every cold start for every
    // user, including anonymous visitors and SEO crawls.
    final lock = ref.watch(currentUserProvider).value?.lock;
    final isLocked = lock != null;

    if (!isLocked ||
        RootShellRouteData._isFullBleed(_location) ||
        _isGameReplay(_fullPath) ||
        _isIdentityCheck(_location)) {
      return RootShellRouteData.wrapShellChild(
        _location,
        _fullPath,
        _navigator,
      );
    }

    // A BAN closes the wallet (EG-782): the server refuses the history and
    // the withdrawal alike, so neither is drawn over the lockout.
    if (lock.kind != .ban &&
        (_isWithdrawal(_location) || _isHistory(_location))) {
      // The navigator holds only the dialog — the lockout's Withdraw goes
      // there rather than pushing it over a page the player may not see — so
      // the lockout shows through the barrier.
      return Stack(
        fit: .expand,
        children: [
          const LockoutPage(),
          Material(type: .transparency, child: _navigator),
        ],
      );
    }

    return const LockoutPage();
  }

  /// Matched on the route PATTERN, as [RootShellRouteData.hasOwnBottomBar]
  /// is: `/:id` is the catch-all, and no location test could tell a game id
  /// from the next literal route somebody adds.
  static bool _isGameReplay(String? fullPath) => fullPath == '/:id';

  static bool _isIdentityCheck(String location) =>
      location == '/settings/verification';

  static bool _isWithdrawal(String location) =>
      location == '/wallet/withdraw' ||
      location.startsWith('/wallet/withdraw/');

  static bool _isHistory(String location) => location == '/wallet/history';
}

class EligibleJurisdictionsRoute extends GoRouteData
    with $EligibleJurisdictionsRoute {
  const EligibleJurisdictionsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const EligibleJurisdictionsPage();
  }
}

class TermsRoute extends GoRouteData with $TermsRoute {
  const TermsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: legal_pages.loadLibrary,
      builder: () => legal_pages.TermsPage(),
    );
  }
}

class PrivacyRoute extends GoRouteData with $PrivacyRoute {
  const PrivacyRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: legal_pages.loadLibrary,
      builder: () => legal_pages.PrivacyPage(),
    );
  }
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const HomePage();
  }
}

class WelcomeRoute extends GoRouteData with $WelcomeRoute {
  const WelcomeRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const LandingPage();
  }
}

class OnboardingRoute extends GoRouteData with $OnboardingRoute {
  const OnboardingRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const OnboardingPage();
  }
}

class PuzzlesRoute extends GoRouteData with $PuzzlesRoute {
  const PuzzlesRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const PuzzlesPage();
  }
}

/// One solving session. The id is the server's — the page reads the whole
/// session back from it, so a refresh or a shared link resumes rather than
/// restarts.
class PuzzleSessionRoute extends GoRouteData with $PuzzleSessionRoute {
  const PuzzleSessionRoute(this.sessionId);

  final String sessionId;

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return PuzzleSessionPage(sessionId: sessionId);
  }
}

class WatchRoute extends GoRouteData with $WatchRoute {
  const WatchRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const WatchPage();
  }
}

class MyProfileRoute extends GoRouteData with $MyProfileRoute {
  const MyProfileRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const ProfilePage(nickname: null);
  }
}

class MyProfileTabRoute extends GoRouteData with $MyProfileTabRoute {
  const MyProfileTabRoute(this.tab);

  /// One archived verdict, by the `?case=` key the tab below already reads.
  ///
  /// Hand-built rather than a typed field: `case` is a Dart keyword, so it
  /// cannot be one, and the key is a shipped address people may already hold.
  /// Every producer goes through here so the two cannot drift (EG-671).
  static String tribunalCase(int caseId) =>
      '${const MyProfileTabRoute('tribunal').location}?case=$caseId';

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String tab;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ProfilePage(
      nickname: null,
      tab: tab,
      // `?case=<id>` opens one archived verdict. A query parameter rather than
      // a path segment, because the tab is the page and the case is a position
      // inside it.
      initialCaseId: int.tryParse(state.uri.queryParameters['case'] ?? ''),
    );
  }
}

class JoinRoute extends GoRouteData with $JoinRoute {
  const JoinRoute(this.code);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String code;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return JoinPage(code: code);
  }
}

class UserProfileRoute extends GoRouteData with $UserProfileRoute {
  const UserProfileRoute(this.nickname);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String nickname;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ProfilePage(nickname: nickname);
  }
}

class UserProfileTabRoute extends GoRouteData with $UserProfileTabRoute {
  const UserProfileTabRoute(this.nickname, this.tab);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String nickname;
  final String tab;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ProfilePage(nickname: nickname, tab: tab);
  }
}

/// The notification centre (`/notifications`).
///
/// A real route rather than a phone-only sheet: notifications deep-link from
/// push, and "open the app on the bell" has to survive a cold start and a
/// reload. On wide windows the header dropdown is still the primary surface —
/// this page renders the same list either way.
class NotificationsRoute extends GoRouteData with $NotificationsRoute {
  const NotificationsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const NotificationsPage();
  }
}

/// The inbox.
///
/// The paths match what the server's `NotificationLink` already composes for a
/// DIRECT_MESSAGE notification, so the bell deep-links into a thread with no
/// client-side mapping at all.
class MessagesRoute extends GoRouteData with $MessagesRoute {
  const MessagesRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const MessagesPage();
  }
}

/// One thread.
class ConversationRoute extends GoRouteData with $ConversationRoute {
  const ConversationRoute(this.conversationId);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final int conversationId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ConversationPage(conversationId: conversationId);
  }
}

/// A memorable URL for the invite programme, redirecting onto the profile tab
/// that owns it.
///
/// A redirect rather than a second host for the same widget: the invite list,
/// the funnel and the reward ledger are all private, so the tab is rendered for
/// the signed-in user only ([ProfilePage] registers it `if (isOwn)`). Sending
/// `/referrals` to `/@me/referrals` keeps one canonical location, and inherits
/// that path's auth gate — a signed-out visitor lands on sign-in and is
/// returned here afterwards, rather than reaching a page with nothing on it.
class ReferralsRoute extends GoRouteData with $ReferralsRoute {
  const ReferralsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  /// Where `/referrals` forwards to. Exposed so the redirect can be pinned
  /// without standing up a router.
  @visibleForTesting
  static String get destination =>
      const MyProfileTabRoute('referrals').location;

  @override
  String? redirect(BuildContext context, GoRouterState state) => destination;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SizedBox.shrink();
}

class PlayersRoute extends GoRouteData with $PlayersRoute {
  const PlayersRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const PlayersPage();
  }
}

/// The pre-game wait. Deliberately carries no id: a player has at most one
/// search at a time and the server keys it by them, so the screen asks "where
/// am I?" rather than being told — which is what makes a reload resume rather
/// than start a second search.
class PlayRoute extends GoRouteData with $PlayRoute {
  const PlayRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const MatchmakingPage();
  }
}

class SettingsRoute extends GoRouteData with $SettingsRoute {
  const SettingsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const SettingsPage();
  }
}

/// Identity verification (`/settings/verification`).
///
/// A route rather than a step inside the withdrawal form: the decision arrives
/// hours later, and the notification announcing it has to have somewhere to
/// land. The withdrawal form links here too, which is the other half of why it
/// cannot live inside that form.
class VerificationRoute extends GoRouteData with $VerificationRoute {
  const VerificationRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const KycVerificationPage();
  }
}

class SettingsSectionRoute extends GoRouteData with $SettingsSectionRoute {
  const SettingsSectionRoute(this.section);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String section;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return SettingsPage(sectionSlug: section);
  }
}

/// The fair-play appeal (`/appeal`).
///
/// Carries no case id: a player has at most one lock and the lock names the
/// case, so the screen asks "which case am I appealing?" rather than being
/// told — which is what makes the notification's deep link a single stable URL
/// and a reload resume rather than 404.
class AppealRoute extends GoRouteData with $AppealRoute {
  const AppealRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AppealPage();
  }
}

/// The fair-play explainer (`/fair-play`): what the server does on a staked
/// session, how a case is decided, and what a confirmed case pays back.
///
/// Where the puzzle hub's "How it works" leads. An ordinary shell page — it
/// wants the app bar and the drawer — and not full-bleed, unlike the appeal:
/// nobody reads it from behind a lock, they read it before staking.
class FairPlayRoute extends GoRouteData with $FairPlayRoute {
  const FairPlayRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const FairPlayPage();
  }
}

/// The variants guide (`/variants`): every variant the app plays, with its
/// starting position, its rules and the time controls. Public — it is read
/// before the first game, so it asks for no account.
class VariantsGuideRoute extends GoRouteData with $VariantsGuideRoute {
  const VariantsGuideRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: content_pages.loadLibrary,
      builder: () => content_pages.VariantsGuidePage(),
    );
  }
}

/// The careers page (`/careers`).
class CareersRoute extends GoRouteData with $CareersRoute {
  const CareersRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: content_pages.loadLibrary,
      builder: () => content_pages.CareersPage(),
    );
  }
}

/// The contact page (`/contact`): every way to reach us, in one place.
class ContactRoute extends GoRouteData with $ContactRoute {
  const ContactRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: content_pages.loadLibrary,
      builder: () => content_pages.ContactPage(),
    );
  }
}

/// The blog's list of posts (`/blog`).
class BlogRoute extends GoRouteData with $BlogRoute {
  const BlogRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: content_pages.loadLibrary,
      builder: () => content_pages.BlogPage(),
    );
  }
}

/// One blog post (`/blog/{slug}`). An unknown slug renders the not-found page
/// in place, so the address a reader followed stays the one they see.
class BlogPostRoute extends GoRouteData with $BlogPostRoute {
  const BlogPostRoute(this.slug);

  final String slug;

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: content_pages.loadLibrary,
      builder: () => content_pages.BlogPostPage(slug: slug),
    );
  }
}

/// The public brand directory and the partnership pitch.
///
/// Public, indexed and reachable signed-out: this is where a tournament's brand
/// band and the footer both lead, and it is the crawl path to every sponsor
/// page.
class SponsorsRoute extends GoRouteData with $SponsorsRoute {
  const SponsorsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const SponsorsPage();
  }
}

/// One brand's public page.
class SponsorRoute extends GoRouteData with $SponsorRoute {
  const SponsorRoute(this.slug);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String slug;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return SponsorPage(slug: slug);
  }
}

/// The sponsorship review queue. Authenticated; the page itself answers
/// not-found to anyone who is not an administrator.
class AdminSponsorsRoute extends GoRouteData with $AdminSponsorsRoute {
  const AdminSponsorsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AdminSponsorsPage();
  }
}

/// Test money for the stand (EG-709). Authenticated; the page itself answers
/// not-found to anyone who is not an administrator.
class AdminTestMoneyRoute extends GoRouteData with $AdminTestMoneyRoute {
  const AdminTestMoneyRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AdminTestMoneyPage();
  }
}

/// The live promotions (EG-815). Public: a guest sees the campaigns and is
/// asked to sign in where their progress would be.
class PromotionsRoute extends GoRouteData with $PromotionsRoute {
  const PromotionsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const PromotionsPage();
  }
}

/// One promotion's page and its Pawn Promotion board. Public, like the list.
class PromotionRoute extends GoRouteData with $PromotionRoute {
  const PromotionRoute(this.campaignId);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final int campaignId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return PromotionPage(campaignId: campaignId);
  }
}

/// The user roles admin (EG-827). Authenticated; the page itself answers
/// not-found to anyone who is not an administrator.
class AdminUsersRoute extends GoRouteData with $AdminUsersRoute {
  const AdminUsersRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: admin_pages.loadLibrary,
      builder: () => admin_pages.AdminUsersPage(),
    );
  }
}

/// The identity review queue (EG-844). Authenticated; the page itself
/// answers not-found to anyone who is not an administrator.
class AdminKycRoute extends GoRouteData with $AdminKycRoute {
  const AdminKycRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AdminKycPage();
  }
}

/// Loads every deferred page part (EG-880). Off the web the parts are not
/// split files, but the VM still requires each `loadLibrary` before use: the
/// app calls this before `runApp`, and a test pumping one of these routes in
/// `setUpAll`.
Future<void> preloadDeferredPages() => Future.wait([
  admin_pages.loadLibrary(),
  content_pages.loadLibrary(),
  legal_pages.loadLibrary(),
  kickstarter_pages.loadLibrary(),
]);

/// The PlayInChess Board's Kickstarter landing (EG-876). Public. `?ref=` is
/// the creator tag a `/r/{tag}` link brought, kept first-touch for 30 days;
/// `?confirm=` is a launch alert's mailed link, confirmed on arrival.
class KickstarterLandingRoute extends GoRouteData
    with $KickstarterLandingRoute {
  const KickstarterLandingRoute({this.ref, this.confirm});

  final String? ref;
  final String? confirm;

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: kickstarter_pages.loadLibrary,
      builder: () => kickstarter_pages.KickstarterLandingPage(
        refTag: ref,
        confirmToken: confirm,
      ),
    );
  }
}

/// The public backers wall (EG-877).
class BackersWallRoute extends GoRouteData with $BackersWallRoute {
  const BackersWallRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: kickstarter_pages.loadLibrary,
      builder: () => kickstarter_pages.BackersWallPage(),
    );
  }
}

/// The Kickstarter creator program (EG-875). Public: a creator applies before
/// any account exists. `?confirm=` is the token of the link the application
/// mails, confirmed on arrival.
class CreatorsProgramRoute extends GoRouteData with $CreatorsProgramRoute {
  const CreatorsProgramRoute({this.confirm});

  final String? confirm;

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: kickstarter_pages.loadLibrary,
      builder: () =>
          kickstarter_pages.CreatorsProgramPage(confirmToken: confirm),
    );
  }
}

/// The creator program's terms, a reading page like `/terms`.
class CreatorTermsRoute extends GoRouteData with $CreatorTermsRoute {
  const CreatorTermsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: legal_pages.loadLibrary,
      builder: () => legal_pages.CreatorTermsPage(),
    );
  }
}

/// A creator's own dashboard. Authenticated: the account's confirmed email
/// is what ties it to the application.
class CreatorDashboardRoute extends GoRouteData with $CreatorDashboardRoute {
  const CreatorDashboardRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: kickstarter_pages.loadLibrary,
      builder: () => kickstarter_pages.CreatorDashboardPage(),
    );
  }
}

/// The Kickstarter admin (EG-874, EG-875). Authenticated; the page itself
/// answers not-found to anyone who is not an administrator.
class AdminKickstarterRoute extends GoRouteData with $AdminKickstarterRoute {
  const AdminKickstarterRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return DeferredPage(
      load: kickstarter_pages.loadLibrary,
      builder: () => kickstarter_pages.AdminKickstarterPage(),
    );
  }
}

/// The promotions admin (EG-815). Authenticated; the page itself answers
/// not-found to anyone who is not an administrator.
class AdminPromotionsRoute extends GoRouteData with $AdminPromotionsRoute {
  const AdminPromotionsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AdminPromotionsPage();
  }
}

/// A new campaign's form. Admin only, as [AdminPromotionsRoute].
class AdminPromotionNewRoute extends GoRouteData with $AdminPromotionNewRoute {
  const AdminPromotionNewRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AdminPromotionEditPage();
  }
}

/// One campaign's form: editable while a draft, read-only once published.
class AdminPromotionEditRoute extends GoRouteData
    with $AdminPromotionEditRoute {
  const AdminPromotionEditRoute(this.campaignId);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final int campaignId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return AdminPromotionEditPage(campaignId: campaignId);
  }
}

/// The brands the viewer acts for. Authenticated, and never indexed.
class BrandsRoute extends GoRouteData with $BrandsRoute {
  const BrandsRoute({this.package});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  /// The package chosen on /sponsors (`series`), carried into the campaign
  /// dialog this page opens.
  final String? package;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return BrandsPage(package: package);
  }
}

/// One brand's own dashboard.
class BrandRoute extends GoRouteData with $BrandRoute {
  const BrandRoute(this.slug, {this.focus});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String slug;

  /// A part of the page to bring into view and mark (`team`), for a link from
  /// somewhere that knows what the owner has to do here.
  final String? focus;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return BrandPage(slug: slug, focus: focus);
  }
}

/// Launching a sponsored tournament, brand-first.
class BrandLaunchRoute extends GoRouteData with $BrandLaunchRoute {
  const BrandLaunchRoute(this.slug, {this.campaign});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String slug;

  /// Which campaign funds the event, when the organizer arrived from one.
  ///
  /// A query parameter rather than a preset on the create draft: the pre-flight
  /// keeps its choice in local state and writes it into the draft on continue,
  /// so anything set beforehand would be silently overwritten.
  final String? campaign;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return BrandLaunchPage(
      slug: slug,
      campaignId: int.tryParse(campaign ?? ''),
    );
  }
}

/// One campaign of a brand: its budget, and the events it paid for.
class BrandCampaignRoute extends GoRouteData with $BrandCampaignRoute {
  const BrandCampaignRoute(this.slug, this.campaignId);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String slug;

  /// A `String`, like every other path parameter here, and parsed at this
  /// boundary. A generated `int` parser throws inside the router on a junk
  /// segment, where this renders the not-found page the same as any other bad
  /// address would.
  final String campaignId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final id = int.tryParse(campaignId);

    if (id == null) return const NotFoundPage();

    return BrandCampaignPage(slug: slug, campaignId: id);
  }
}

class NotFoundRoute extends GoRouteData with $NotFoundRoute {
  const NotFoundRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const NotFoundPage();
  }
}

class SignInRoute extends GoRouteData with $SignInRoute {
  const SignInRoute({this.from});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  /// The location a signed-out user was bounced from, returned to after login.
  final String? from;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return SignInPage(from: from);
  }
}

class SignUpRoute extends GoRouteData with $SignUpRoute {
  const SignUpRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const SignUpPage();
  }
}

class ForgotPasswordRoute extends GoRouteData with $ForgotPasswordRoute {
  const ForgotPasswordRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const ForgotPasswordPage();
  }
}

class ResetPasswordRoute extends GoRouteData with $ResetPasswordRoute {
  const ResetPasswordRoute(this.token);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String token;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ResetPasswordPage(token: token);
  }
}

/// The shared "add funds" entry point (`/wallet/deposit`), reached from the
/// header balance pill, the home page, the profile wallet tabs and every
/// insufficient-balance prompt.
///
/// A modal that is also a real route. It draws over whatever the user was doing
/// — nobody leaves the lobby to top up — while staying deep-linkable and
/// reload-proof, which this flow needs: it runs from an amount through a live
/// wait to a credited screen, and the address must survive the user going off
/// to their wallet app and coming back.
///
/// [amount] pre-fills the field, so a prompt that already knows the shortfall
/// can ask for exactly that much.
///
/// Callers already inside a dialog must still close it before pushing this: a
/// `showDialog` sits on the root navigator and would cover this one, which
/// lives on the shell.
class WalletDepositRoute extends GoRouteData with $WalletDepositRoute {
  const WalletDepositRoute({this.amount});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final double? amount;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => WalletDepositDialog(prefillUsd: amount),
      barrierColor: Palette.overlayScrim,
      key: state.pageKey,
    );
  }
}

/// The withdrawal form (`/wallet/withdraw`), reached from the balance popover
/// and the profile's Balance and Wallet tabs.
///
/// A modal that is also a real route, for the same reason as
/// [WalletDepositRoute]: money is a layer over whatever the user was doing, not
/// a place they have to travel to. Nothing to pre-fill — the amount is the
/// point of the form, and the balance it is judged against is read live.
class WalletWithdrawRoute extends GoRouteData with $WalletWithdrawRoute {
  const WalletWithdrawRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => const WalletWithdrawDialog(),
      barrierColor: Palette.overlayScrim,
      key: state.pageKey,
    );
  }
}

/// One withdrawal's progress (`/wallet/withdraw/:id`).
///
/// Where the form goes once it has filed something, and where the popover's
/// "processing" row points. Its own route rather than a step inside the form:
/// a payout takes minutes, so the link has to survive a reload, a shared tab
/// and a mail about the request.
class WalletWithdrawStatusRoute extends GoRouteData
    with $WalletWithdrawStatusRoute {
  const WalletWithdrawStatusRoute(this.id);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final int id;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => WalletWithdrawStatusDialog(id: id),
      barrierColor: Palette.overlayScrim,
      key: state.pageKey,
    );
  }
}

/// Deposits and withdrawals of the last 30 days (`/wallet/history`), reached
/// from the account menu's History and a settled withdrawal's View history.
///
/// A modal that is also a real route, like the rest of the wallet layer: the
/// history is looked at over whatever the player was doing, and the link
/// survives a reload.
class WalletHistoryRoute extends GoRouteData with $WalletHistoryRoute {
  const WalletHistoryRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => const WalletHistoryDialog(),
      barrierColor: Palette.overlayScrim,
      key: state.pageKey,
    );
  }
}

/// One game (`/:id`), live or finished.
///
/// [round] (`?round=n`) is a link to one round of a staked series — what a
/// row of the profile's history opens, now that the history lists rounds
/// (EG-490). It points the post-game analysis at that round instead of the
/// last; on a live game, or a round the match never had, it does nothing.
///
/// [tab] (`?tab=game|chat|analysis`) is the section a phone opens on — the
/// board unless it says `chat`; the wider tiers show both side by side.
class GameRoute extends GoRouteData with $GameRoute {
  const GameRoute(this.id, {this.round, this.tab});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String id;
  final int? round;
  final String? tab;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return GamePage(gameId: id, round: round, tab: tab);
  }
}

class EmailConfirmRoute extends GoRouteData with $EmailConfirmRoute {
  const EmailConfirmRoute(this.token);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String token;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return EmailConfirmPage(token: token);
  }
}

/// The tournaments lobby.
class TournamentsRoute extends GoRouteData with $TournamentsRoute {
  const TournamentsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const TournamentsPage();
  }
}

/// One tournament. Public, so a shared link lands for a guest; [invite] is the
/// private event's short code, carried over from a `/t/{code}` link.
class TournamentRoute extends GoRouteData with $TournamentRoute {
  const TournamentRoute(this.id, {this.invite});

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String id;
  final String? invite;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return TournamentPage(tournamentId: id, invite: invite);
  }
}

/// A private tournament's invite link. Resolves the short code and forwards to
/// the tournament itself, carrying the code as the entry token.
class TournamentInviteRoute extends GoRouteData with $TournamentInviteRoute {
  const TournamentInviteRoute(this.code);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String code;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return TournamentInvitePage(code: code);
  }
}
