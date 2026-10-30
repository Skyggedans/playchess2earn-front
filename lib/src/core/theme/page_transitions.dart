import 'package:flutter/material.dart';

/// A page transition that is over before it starts.
///
/// The product is a browser app, where clicking a link swaps the page. Flutter
/// brings a native app's page animation instead, and brings a *different* one
/// per platform: [MaterialRouteTransitionMixin] looks the builder up by the
/// running [TargetPlatform], so the same navigation slid in horizontally for a
/// visitor on macOS or iOS and zoomed for one on Linux, Windows or Android.
/// The lobby-to-board hop put that in front of a live game.
///
/// The duration is zero, not just unused. A route reads its
/// `transitionDuration` off this builder, so one that animated nothing over
/// Flutter's default 300-450 ms would still spend those frames doing it.
class InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const InstantPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

/// [InstantPageTransitionsBuilder] for every platform there is.
///
/// Generated from `TargetPlatform.values` rather than written out key by key:
/// a platform missing from this map is not an error anywhere, it silently
/// falls back to Flutter's animated default for that platform alone — so a
/// hand-written list would hand the effect back to one kind of visitor the day
/// Flutter added a platform to the enum.
final instantPageTransitions = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values)
      platform: const InstantPageTransitionsBuilder(),
  },
);
