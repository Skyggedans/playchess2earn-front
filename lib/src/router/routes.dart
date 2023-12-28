import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/pages/pages.dart';

part 'routes.g.dart';

@TypedGoRoute<HomeRoute>(
  path: '/',
  routes: [
    TypedGoRoute<SignInRoute>(path: 'signin'),
    TypedGoRoute<SignUpRoute>(path: 'signup'),
  ],
)
class HomeRoute extends GoRouteData {
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const HomePage();
  }
}

@TypedGoRoute<UserProfileRoute>(path: '/@/:id')
class UserProfileRoute extends GoRouteData {
  const UserProfileRoute(this.id);

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const Center(
      child: Text('Here will be the user profile page soon'),
    );
  }
}

class SignInRoute extends GoRouteData {
  const SignInRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => const SignInDialog(),
    );
  }
}

class SignUpRoute extends GoRouteData {
  const SignUpRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return DialogPage(
      builder: (_) => const SignUpDialog(),
    );
  }
}

@TypedGoRoute<TournamentRoute>(path: '/tournament/:id')
class TournamentRoute extends GoRouteData {
  const TournamentRoute(this.id);

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const Center(
      child: Text('Here will be the tournament page soon'),
    );
  }
}
