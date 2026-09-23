import 'package:patrol_finders/patrol_finders.dart';

/// The Patrol finders' config for an ordinary screen: `tap`, `enterText` and
/// `scrollTo` pump until the tree settles (or ten seconds of fake time pass),
/// and wait up to ten for the widget they act on.
///
/// Wrap a `WidgetTester` in a test body with
/// `final $ = PatrolTester(tester: tester, config: patrolConfig);` — the
/// config is a required argument in `patrol_finders` 3.6.
const patrolConfig = PatrolTesterConfig();

/// For screens that never settle: a ticking clock, a `Timer.periodic`, a
/// `repeat()`ed animation. `trySettle` would pump through its whole timeout
/// on every action there and move the fake clock by as much, so these pump a
/// single frame after each action and the test pumps any further time itself.
const clockScreenConfig = PatrolTesterConfig(
  settlePolicy: .noSettle,
  settleTimeout: Duration(seconds: 1),
);
