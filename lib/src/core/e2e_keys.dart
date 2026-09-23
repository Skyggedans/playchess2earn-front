import 'package:flutter/foundation.dart';

/// Stable handles on the controls the end-to-end test drives.
///
/// One place for the app and the tests (widget tests and the Patrol web test
/// under `patrol_test/`) to share, in `core` so any feature can label its own
/// widgets without importing another feature's presentation. A key here is a
/// contract: rename or move the widget, keep the key on it.
///
/// The first-game flow, with the finder for each step (Patrol `$`):
///
/// 1. Signed-out start: `/` redirects to `/welcome`.
///    `await $(E2eKeys.signInEntry).tap();` — the header's "Sign in". It sits
///    in the landing's own nav and in the app shell's header, so on a page
///    that shows both it can match twice; `tap()` takes the first visible.
///    (A test holding the container can equally
///    `container.read(routerProvider).go('/signin')`.)
/// 2. `/signin`:
///    `await $(E2eKeys.signInEmail).enterText(email);`
///    `await $(E2eKeys.signInPassword).enterText(password);`
///    `await $(E2eKeys.signInSubmit).tap();`
///    A finished-onboarding account lands on `/`, the home page, whose lobby
///    board lists the waiting public games — no further navigation.
/// 3. The lobby row of black's game, found by the creator's nickname (the id
///    is the server's, unknown when the test is compiled):
///    `await $(E2eKeys.lobbyJoin(blackNickname)).scrollTo().tap();`
///    The key sits on the row's Join button, one per row, never on siblings,
///    so it cannot collide; it names one row as long as black has one waiting
///    game on the page, which the black script arranges (add `.first` if a
///    run ever leaves two). Your own row offers Boost instead, never this key.
///    Joining navigates to `/<gameId>`; the board is `ValueKey('board-container')`.
/// 4. Resign after the moves (the flag is enabled once both sides have moved):
///    `await $(E2eKeys.gameResign).scrollTo().tap();`
///    `await $(E2eKeys.gameResignConfirm).tap();` — within five seconds, the
///    confirmation withdraws itself after that.
///    Both live in the game controls, which every layout shows (beside the
///    move list, or under the compact move bar on a phone).
/// 5. The ending: `await $(E2eKeys.gameResult).waitUntilVisible();` and then
///    `$(E2eKeys.gameResult).$(t.game.result.youLost)` for the headline.
abstract final class E2eKeys {
  /// The header's "Sign in" button, shown to a signed-out visitor.
  static const signInEntry = ValueKey<String>('e2e-sign-in-entry');

  /// The sign-in page's e-mail field.
  static const signInEmail = ValueKey<String>('e2e-sign-in-email');

  /// The sign-in page's password field.
  static const signInPassword = ValueKey<String>('e2e-sign-in-password');

  /// The sign-in page's password submit button.
  static const signInSubmit = ValueKey<String>('e2e-sign-in-submit');

  /// The Join button on the lobby row of the game [creatorNickname] waits in.
  static ValueKey<String> lobbyJoin(String creatorNickname) =>
      ValueKey<String>('e2e-lobby-join:$creatorNickname');

  /// The game controls' resign flag.
  static const gameResign = ValueKey<String>('e2e-game-resign');

  /// The Send button of the resign confirmation the flag opens.
  static const gameResignConfirm = ValueKey<String>('e2e-game-resign-confirm');

  /// The root of the result card shown once the game has ended.
  static const gameResult = ValueKey<String>('e2e-game-result');
}
