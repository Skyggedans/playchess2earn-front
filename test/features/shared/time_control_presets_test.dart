import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';

/// The preset vocabulary the create-game form and the tournament wizard share.
///
/// The wizard groups it by speed bucket at render time; these pin that the
/// grouping is a partition (nothing lost, nothing counted twice) and that no
/// bucket ends up a heading over one lone chip.
void main() {
  test('the buckets together hold every preset exactly once', () {
    final grouped = GameSpeedClass.values.expand(popularTimeControlsOf);

    expect(grouped, unorderedEquals(popularTimeControls));
  });

  test('no bucket is a heading over a lone chip', () {
    for (final speed in GameSpeedClass.values) {
      expect(
        popularTimeControlsOf(speed),
        hasLength(greaterThanOrEqualTo(2)),
        reason: '$speed has fewer than two presets to offer',
      );
    }
  });

  test('a bucket only holds presets that land in it', () {
    for (final speed in GameSpeedClass.values) {
      for (final (minutes, seconds) in popularTimeControlsOf(speed)) {
        expect(GameSpeedClass.fromTimeControl(minutes, seconds), speed);
      }
    }
  });

  test('the design frame\'s four presets are all offered', () {
    expect(
      popularTimeControls,
      containsAll([(1, 0), (3, 0), (10, 0), (30, 20)]),
    );
  });

  test('the design frame\'s presets land where its headings put them', () {
    expect(popularTimeControlsOf(.bullet), contains((1, 0)));
    expect(popularTimeControlsOf(.blitz), contains((3, 0)));
    expect(popularTimeControlsOf(.rapid), contains((10, 0)));
    expect(popularTimeControlsOf(.classical), contains((30, 20)));
  });
}
