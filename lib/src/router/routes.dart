import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/pages/pages.dart';

part 'routes.g.dart';

@TypedGoRoute<HomeRoute>(path: '/')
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
