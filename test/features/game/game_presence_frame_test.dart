import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_presence_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game_presence.dart';

/// The presence frame carries two clocks: the disconnect deadline (`fd`) and,
/// in a Full game, each side's capture deadline (`wcd`/`bcd`, GR-PRES-17).
void main() {
  test('a capture deadline on the frame reaches the presence', () {
    final presence = gamePresenceModelToEntity(
      GamePresenceModel.fromJson({'id': 'g1', 'wcd': 1790000030000}),
    );

    final deadline = DateTime.fromMillisecondsSinceEpoch(1790000030000);

    expect(presence.whiteCaptureDeadline, deadline);
    expect(presence.captureDeadline(.white), deadline);
    expect(presence.captureDeadline(.black), isNull);
  });

  test('a frame without capture deadlines has none', () {
    final presence = gamePresenceModelToEntity(
      GamePresenceModel.fromJson({'id': 'g1'}),
    );

    expect(presence.whiteCaptureDeadline, isNull);
    expect(presence.blackCaptureDeadline, isNull);
    expect(presence.captureDeadline(.white), isNull);
    expect(presence.captureDeadline(.black), isNull);
  });

  test('a disconnect deadline and a capture deadline are told apart', () {
    final presence = gamePresenceModelToEntity(
      GamePresenceModel.fromJson({
        'id': 'g1',
        'fd': 1790000060000,
        'bcd': 1790000030000,
      }),
    );

    expect(
      presence.forfeitDeadline,
      DateTime.fromMillisecondsSinceEpoch(1790000060000),
    );
    expect(
      presence.captureDeadline(.black),
      DateTime.fromMillisecondsSinceEpoch(1790000030000),
    );
    expect(presence.captureDeadline(.white), isNull);
  });
}
