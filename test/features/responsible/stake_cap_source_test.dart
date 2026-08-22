import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

ResponsibleState _state({double? own, double? platform}) => ResponsibleState(
  limits: [
    if (own != null)
      ResponsibleLimit(field: ResponsibleLimitField.stakePerGame, capUsd: own),
  ],
  platformStakeCapUsd: platform,
);

void main() {
  test('with only a self-set limit, that is the cap', () {
    final state = _state(own: 25);

    expect(state.stakeCapUsd, 25);
    expect(state.isStakeCapPlatform, isFalse);
  });

  test('with only a band cap, that is the cap', () {
    final state = _state(platform: 10);

    expect(state.stakeCapUsd, 10);
    expect(state.isStakeCapPlatform, isTrue);
  });

  /// The form has one field to constrain and the player has one ceiling, so the
  /// lower of the two wins — whichever it is.
  test('the lower of the two binds', () {
    expect(_state(own: 25, platform: 10).stakeCapUsd, 10);
    expect(_state(own: 5, platform: 10).stakeCapUsd, 5);
  });

  /// Which one binds decides the copy: "the limit you set" is something they
  /// can go and change, and "your reputation caps this" is not.
  test('the binding cap knows whose it is', () {
    expect(_state(own: 25, platform: 10).isStakeCapPlatform, isTrue);
    expect(_state(own: 5, platform: 10).isStakeCapPlatform, isFalse);
  });

  test('with neither, there is no cap', () {
    expect(_state().stakeCapUsd, isNull);
    expect(_state().isStakeCapPlatform, isFalse);
  });
}
