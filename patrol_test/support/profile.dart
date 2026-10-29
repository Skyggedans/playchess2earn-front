import 'package:flutter_test/flutter_test.dart';

/// What the back repo's `scripts/e2e-profile.sh` seeded, passed by
/// `tool/e2e_web.sh` to a file marked `// e2e-needs: profile <role>`.
const profileRole = String.fromEnvironment('E2E_PROFILE_ROLE');

/// Black's nickname — the friend whose row white's Friends tab is about.
const profileFriend = String.fromEnvironment('E2E_PROFILE_FRIEND');

/// How many days back the seed dated white's oldest notification, so the
/// centre has a row under "Earlier" and not only under "Today". Empty unless
/// the marker's word was `notifications`.
const profileAgedDays = String.fromEnvironment('E2E_PROFILE_AGED');

/// Fails at once, by name, when the seed did not reach the test — before a
/// wait for a friend's row that would time out a minute later for no visible
/// reason.
void requireProfile({bool isAged = false}) {
  expect(
    [
      profileRole,
      profileFriend,
      if (isAged) profileAgedDays,
    ].every((value) => value.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_PROFILE_ROLE and E2E_PROFILE_FRIEND'
        '${isAged ? ' and E2E_PROFILE_AGED' : ''} '
        '(scripts/e2e-profile.sh prints them)',
  );
}
