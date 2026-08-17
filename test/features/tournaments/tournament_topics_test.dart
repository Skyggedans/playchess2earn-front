import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/data/datasources/tournament_topics.dart';

/// Regression guard for the escaped-interpolation bug.
///
/// Both destinations were written as `'/topic/.../\$id'` in single quotes, so
/// the `$` was escaped and every client subscribed to a literal topic. The
/// arena one was merely dead. The per-user one is matched server-side by
/// `ownUserDestination()`, which compares `{userId}` to the principal's id —
/// the literal `$userId` never matches, the SUBSCRIBE is denied, and a denied
/// SUBSCRIBE closes the whole STOMP connection.
void main() {
  group('TournamentTopics', () {
    test('interpolates the arena topic', () {
      expect(TournamentTopics.arena('abc123'), '/topic/tournament/abc123');
    });

    test('interpolates the per-user topic', () {
      expect(TournamentTopics.user(42), '/topic/user/42/tournament');
    });

    test('no destination carries a literal dollar sign', () {
      expect(TournamentTopics.arena('abc123'), isNot(contains(r'$')));
      expect(TournamentTopics.user(42), isNot(contains(r'$')));
    });

    test('the per-user topic matches the /topic/user/{userId}/** rule', () {
      // The server binds {userId} out of this position; if the segment is not
      // the bare id the authorization manager denies the subscribe.
      expect(TournamentTopics.user(7).split('/'), [
        '',
        'topic',
        'user',
        '7',
        'tournament',
      ]);
    });
  });
}
