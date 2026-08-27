import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

/// What the wire says about presence and the reputation band, and what the
/// entity makes of it.
void main() {
  UserModel model({Map<String, dynamic>? presence, String? reputationBand}) =>
      UserModel.fromJson({
        'id': 7,
        'nickname': 'susanin',
        'reputation': 80,
        if (presence != null) 'presence': presence,
        if (reputationBand != null) 'reputationBand': reputationBand,
      });

  test('a payload with no presence leaves the entity with none', () {
    // The server omits the whole object when the viewer may not see it, and
    // that has to survive as null rather than becoming a default "offline".
    final user = userModelToUser(model());

    expect(user.presence, isNull);
  });

  test('online arrives without a stamp', () {
    final user = userModelToUser(model(presence: {'online': true}));

    expect(user.presence?.isOnline, isTrue);
    expect(user.presence?.lastSeenAt, isNull);
  });

  test('an offline account carries its stamp as a local DateTime', () {
    final at = DateTime(2026, 8, 28, 18, 30);

    final user = userModelToUser(
      model(
        presence: {'online': false, 'lastSeenAt': at.millisecondsSinceEpoch},
      ),
    );

    expect(user.presence?.isOnline, isFalse);
    expect(user.presence?.lastSeenAt, at);
  });

  test('an offline account with no stamp keeps the null', () {
    final user = userModelToUser(model(presence: {'online': false}));

    expect(user.presence?.isOnline, isFalse);
    expect(user.presence?.lastSeenAt, isNull);
  });

  test('the band comes off the wire, not off the score', () {
    final user = userModelToUser(model(reputationBand: 'WARNING'));

    // 80 would derive to GOOD locally. The server said WARNING, and the server
    // is the one that owns the ladder.
    expect(user.reputation, 80);
    expect(user.reputationBand, ReputationBand.warning);
  });

  test('every band the server can send has a name here', () {
    for (final band in ReputationBand.values) {
      expect(
        userModelToUser(
          model(reputationBand: band.name.toUpperCase()),
        ).reputationBand,
        band,
        reason: '${band.name} must decode',
      );
    }
  });

  test('a band this build has never heard of is null, not a neighbour', () {
    // An unknown rung draws no chip. Guessing the nearest one would paint a
    // colour that means something specific about an account.
    final user = userModelToUser(model(reputationBand: 'PLATINUM'));

    expect(user.reputationBand, isNull);
  });

  test('a payload with no band at all is null too', () {
    expect(userModelToUser(model()).reputationBand, isNull);
  });
}
