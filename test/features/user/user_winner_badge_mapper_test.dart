import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';

/// The winner badges a player's public profile carries (EG-763), and what the
/// entity makes of them.
void main() {
  UserModel model({List<Map<String, dynamic>>? winnerBadges}) =>
      UserModel.fromJson({
        'id': 7,
        'nickname': 'dr_caro_kann',
        'winnerBadges': ?winnerBadges,
      });

  final wonAt = DateTime.utc(2026, 6, 14, 18);

  test('a winner badge on the wire must reach the entity whole', () {
    final user = userModelToUser(
      model(
        winnerBadges: [
          {
            'sponsorId': 3,
            'sponsorSlug': 'nordwing',
            'sponsorName': 'NORDWING',
            'logoUrl': 'https://cdn.example.com/nordwing.png',
            'accent': '#c9d645',
            'place': 1,
            'wonAt': wonAt.millisecondsSinceEpoch,
          },
        ],
      ),
    );

    expect(user.winnerBadges, [
      UserWinnerBadge(
        sponsorId: 3,
        sponsorSlug: 'nordwing',
        sponsorName: 'NORDWING',
        logoUrl: 'https://cdn.example.com/nordwing.png',
        accent: '#c9d645',
        place: 1,
        wonAt: DateTime.fromMillisecondsSinceEpoch(
          wonAt.millisecondsSinceEpoch,
        ),
      ),
    ]);
  });

  test('every badge must arrive, in the order the server sent them', () {
    final user = userModelToUser(
      model(
        winnerBadges: [3, 1]
            .map(
              (place) => <String, dynamic>{
                'sponsorId': 3,
                'sponsorSlug': 'nordwing',
                'sponsorName': 'NORDWING',
                'place': place,
                'wonAt': wonAt.millisecondsSinceEpoch,
              },
            )
            .toList(),
      ),
    );

    expect(user.winnerBadges?.map((badge) => badge.place), [3, 1]);
    expect(user.winnerBadges?.first.logoUrl, isNull);
    expect(user.winnerBadges?.first.accent, isNull);
  });

  test('a payload with no badges — a player with none, or a server from '
      'before EG-763 — must leave the entity with none', () {
    expect(userModelToUser(model()).winnerBadges, isNull);
  });
}
