import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/datasources/mission_topics.dart';

/// The destination is interpolated, never a literal: a denied SUBSCRIBE closes
/// the whole STOMP connection (see `tournament_topics_test.dart`).
void main() {
  test("the player's own mission channel carries their id", () {
    expect(MissionTopics.user(42), '/topic/user/42/missions');
  });

  test('the topic holds no escaped dollar sign', () {
    expect(MissionTopics.user(7), isNot(contains(r'$')));
    expect(MissionTopics.user(7), '/topic/user/7/missions');
  });
}
