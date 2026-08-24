import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_activity_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';

void main() {
  test('a games-played row keeps its rollup and its epoch date', () {
    final model = ProfileActivityModel.fromJson(const {
      'id': 'GAMES_PLAYED:2026-08-20:BULLET',
      'kind': 'GAMES_PLAYED',
      'at': 1755734400000,
      'amountUsd': 12.5,
      'ratingDelta': 17,
      'counts': {
        'games': 12,
        'wins': 8,
        'draws': 1,
        'losses': 3,
        'speed': 'BULLET',
      },
    });

    final entity = profileActivityModelToEntity(model);

    expect(entity.kind, ProfileActivityKind.gamesPlayed);
    expect(entity.at.millisecondsSinceEpoch, 1755734400000);
    expect(entity.amountUsd, 12.5);
    expect(entity.ratingDelta, 17);
    expect(entity.counts?.games, 12);
    expect(entity.counts?.speed, GameSpeedClass.bullet);
  });

  // The server omits the key rather than sending a zero when the viewer may not
  // see it, and the entity has to preserve that: null is "not your business",
  // 0 would be "nothing happened".
  test("a visitor's row carries no money at all, not a zero", () {
    final model = ProfileActivityModel.fromJson(const {
      'id': 'TOURNAMENT_PRIZE:41',
      'kind': 'TOURNAMENT_PRIZE',
      'at': 1755734400000,
      'subjectName': 'Monthly of Prize',
      'targetId': 't1',
    });

    final entity = profileActivityModelToEntity(model);

    expect(entity.amountUsd, isNull);
    expect(entity.subjectName, 'Monthly of Prize');
    expect(entity.targetId, 't1');
  });

  test('a kind this build has never heard of decodes instead of throwing', () {
    final model = ProfileActivityModel.fromJson(const {
      'id': 'SOMETHING_NEW:1',
      'kind': 'SOMETHING_THE_SERVER_GREW_LATER',
      'at': 1755734400000,
    });

    expect(model.kind, ProfileActivityModelKind.UNKNOWN);
    expect(
      profileActivityModelToEntity(model).kind,
      ProfileActivityKind.unknown,
    );
  });

  test('correspondence folds into classical, as everywhere else', () {
    final model = ProfileActivityModel.fromJson(const {
      'id': 'GAMES_PLAYED:2026-08-20:CORRESPONDENCE',
      'kind': 'GAMES_PLAYED',
      'at': 1755734400000,
      'counts': {
        'games': 1,
        'wins': 1,
        'draws': 0,
        'losses': 0,
        'speed': 'CORRESPONDENCE',
      },
    });

    expect(
      profileActivityModelToEntity(model).counts?.speed,
      GameSpeedClass.classical,
    );
  });

  test('earnings map straight through', () {
    final model = UserEarningsModel.fromJson(const {
      'userId': 7,
      'totalUsd': 1240.5,
      'currency': 'USD',
    });

    final entity = userEarningsModelToEntity(model);

    expect(entity.userId, 7);
    expect(entity.totalUsd, 1240.5);
    expect(entity.currency, 'USD');
  });
}
