import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/pages/pages.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/email_confirm_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signin_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/home/presentation/dialogs/add_funds_dialog.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/home/presentation/widgets/main_scaffold.dart';

part 'routes.g.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> shellNavigatorKey = GlobalKey<NavigatorState>();

@TypedShellRoute<RootShellRouteData>(
  routes: [
    TypedGoRoute<HomeRoute>(path: '/'),
    TypedGoRoute<SignInRoute>(path: '/signin'),
    TypedGoRoute<SignUpRoute>(path: '/signup'),
    TypedGoRoute<AddFundsRoute>(path: '/add-funds'),
    TypedGoRoute<GameRoute>(path: '/:id'),
    TypedGoRoute<UserProfileRoute>(path: '/@/:id'),
    TypedGoRoute<EmailConfirmRoute>(path: '/emailconfirm/:token'),
    TypedGoRoute<TournamentRoute>(path: '/tournament/:id'),
  ],
)
class RootShellRouteData extends ShellRouteData {
  const RootShellRouteData();

  static final GlobalKey<NavigatorState> $navigatorKey = shellNavigatorKey;

  @override
  Widget builder(BuildContext context, GoRouterState state, Widget navigator) {
    return MainScaffold(child: navigator);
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

class UserProfileRoute extends GoRouteData with $UserProfileRoute {
  const UserProfileRoute(this.id);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const Center(child: Text('Here will be the user profile page soon'));
  }
}

class SignInRoute extends GoRouteData with $SignInRoute {
  const SignInRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(builder: (_) => SignInDialog());
  }
}

class SignUpRoute extends GoRouteData with $SignUpRoute {
  const SignUpRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(builder: (_) => SignUpDialog());
  }
}

class AddFundsRoute extends GoRouteData with $AddFundsRoute {
  const AddFundsRoute();

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      barrierColor: const Color(0xB3050816),
      builder: (_) => const AddFundsDialog(),
    );
  }
}

class GameRoute extends GoRouteData with $GameRoute {
  const GameRoute(this.id);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return GamePage(gameId: id);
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

class TournamentRoute extends GoRouteData with $TournamentRoute {
  const TournamentRoute(this.id);

  static final GlobalKey<NavigatorState> $parentNavigatorKey =
      shellNavigatorKey;

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const Center(child: Text('Here will be the tournament page soon'));
  }
}
