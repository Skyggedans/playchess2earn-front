import 'package:flutter_test/flutter_test.dart';

/// The arena `scripts/e2e-tournament.sh` seeded; `tool/e2e_web.sh` passes the
/// seed's `E2E_TOURNAMENT_*` output through as defines for a file whose header
/// asks for `// e2e-needs: tournament`.
const tournamentId = String.fromEnvironment('E2E_TOURNAMENT_ID');
const tournamentName = String.fromEnvironment('E2E_TOURNAMENT_NAME');

/// Fails at once, by name, when the seed's defines are missing.
void requireTournament() {
  expect(
    [tournamentId, tournamentName].every((v) => v.isNotEmpty),
    isTrue,
    reason:
        'pass --dart-define E2E_TOURNAMENT_ID and E2E_TOURNAMENT_NAME '
        '(scripts/e2e-tournament.sh prints them)',
  );
}
