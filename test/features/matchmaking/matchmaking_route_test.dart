import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

void main() {
  test('/play is a literal route, declared before the catch-all game id', () {
    // `/:id` matches any single segment, so a literal like `/play` only wins if
    // it is registered first. Getting this wrong sends every search to a game
    // lookup for a game called "play" — a 404, not a crash, which is exactly
    // the kind of regression that ships unnoticed.
    final paths = $appRoutes
        .expand(_flatten)
        .whereType<GoRoute>()
        .map((route) => route.path)
        .toList();

    expect(paths, contains('/play'));
    expect(paths.indexOf('/play'), lessThan(paths.indexOf('/:id')));
  });

  test('the search has no id in its URL', () {
    // A player has at most one search and the server keys it by them, so the
    // screen asks "where am I?" rather than being told — which is what makes a
    // reload resume the search instead of starting a second one.
    expect(const PlayRoute().location, '/play');
  });
}

/// Flattens the generated route tree, whose shell routes hold the real paths.
Iterable<RouteBase> _flatten(RouteBase route) sync* {
  yield route;

  yield* route.routes.expand(_flatten);
}
