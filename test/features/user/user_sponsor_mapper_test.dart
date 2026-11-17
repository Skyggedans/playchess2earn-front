import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_sponsor.dart';

/// The brand a player acts for, as their public profile carries it (EG-756),
/// and what the entity makes of it.
void main() {
  UserModel model({Map<String, dynamic>? sponsor}) =>
      UserModel.fromJson({'id': 7, 'nickname': 'winged', 'sponsor': ?sponsor});

  test('a sponsor on the wire must reach the entity whole', () {
    final user = userModelToUser(
      model(
        sponsor: {
          'id': 3,
          'slug': 'nordwing',
          'name': 'Nordwing',
          'logoUrl': 'https://cdn.example.com/nordwing.png',
          'accent': '#c9d645',
          'verified': true,
        },
      ),
    );

    expect(
      user.sponsor,
      const UserSponsor(
        id: 3,
        slug: 'nordwing',
        name: 'Nordwing',
        logoUrl: 'https://cdn.example.com/nordwing.png',
        accent: '#c9d645',
        isVerified: true,
      ),
    );
  });

  test('a brand with no logo or accent must keep the nulls', () {
    final user = userModelToUser(
      model(
        sponsor: {
          'id': 3,
          'slug': 'nordwing',
          'name': 'Nordwing',
          'verified': false,
        },
      ),
    );

    expect(user.sponsor?.logoUrl, isNull);
    expect(user.sponsor?.accent, isNull);
    expect(user.sponsor?.isVerified, isFalse);
  });

  test('a payload with no sponsor — an unsponsored player, or a server from '
      'before EG-756 — must leave the entity with none', () {
    expect(userModelToUser(model()).sponsor, isNull);
  });
}
