import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/app/router/routes.dart';

/// Closes a wallet dialog that is also a route.
///
/// Opened over a page, it pops back to that page. Landed on directly — a link,
/// a reload, the lockout's Withdraw — there is nothing under it: popping the
/// only page leaves the router nothing to show, so it goes to the lobby
/// instead, which under a lock is the lockout again.
void closeWalletRoute(BuildContext context) {
  final navigator = Navigator.of(context);

  if (navigator.canPop()) {
    navigator.pop();

    return;
  }

  const HomeRoute().go(context);
}
