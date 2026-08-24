import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_activity_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_activity.dart';

/// Real responses from `GET /user/{id}/earnings` and `GET /user/{id}/activity`,
/// captured verbatim from the running backend on 2026-08-24 rather than written
/// by hand. A hand-written fixture agrees with whatever the client expects,
/// which is the one thing a contract test must not do.
///
/// The absences are the point: Jackson omits every null, so `amountUsd` is
/// simply not there on a visitor's view — and a client that read a missing key
/// as zero would tell a stranger somebody earned nothing.
const _earnings = '{"userId":1,"totalUsd":0,"currency":"USD"}';

const _activityVisitor = '''
[{"id":"GAMES_PLAYED:2026-06-30:BLITZ","kind":"GAMES_PLAYED","at":1782836238238,"ratingDelta":-15,"counts":{"games":1,"wins":0,"draws":0,"losses":1,"speed":"BLITZ"}},
 {"id":"GAMES_PLAYED:2026-06-29:BLITZ","kind":"GAMES_PLAYED","at":1782753134884,"ratingDelta":-16,"counts":{"games":1,"wins":0,"draws":0,"losses":1,"speed":"BLITZ"}},
 {"id":"GAMES_PLAYED:2026-06-20:BLITZ","kind":"GAMES_PLAYED","at":1781949581874,"ratingDelta":0,"counts":{"games":1,"wins":1,"draws":0,"losses":0,"speed":"BLITZ"}}]
''';

void main() {
  test('the earnings payload decodes as the header reads it', () {
    final entity = userEarningsModelToEntity(
      UserEarningsModel.fromJson(jsonDecode(_earnings) as Map<String, dynamic>),
    );

    expect(entity.userId, 1);
    expect(entity.totalUsd, 0);
    expect(entity.currency, 'USD');
  });

  test("a visitor's activity feed carries the play but never the money", () {
    final rows = (jsonDecode(_activityVisitor) as List)
        .map(
          (json) => ProfileActivityModel.fromJson(json as Map<String, dynamic>),
        )
        .map(profileActivityModelToEntity)
        .toList();

    expect(rows, hasLength(3));
    expect(rows.first.kind, ProfileActivityKind.gamesPlayed);
    expect(rows.first.counts?.speed, GameSpeedClass.blitz);
    expect(rows.first.counts?.losses, 1);
    expect(rows.first.ratingDelta, -15);

    // Absent, not zero — the server omits the key for a viewer who may not see
    // it, and reading that as $0 would be a different claim entirely.
    expect(rows.every((row) => row.amountUsd == null), isTrue);
  });

  test('the ids are stable enough to key a list on', () {
    final ids = (jsonDecode(_activityVisitor) as List)
        .map(
          (json) =>
              ProfileActivityModel.fromJson(json as Map<String, dynamic>).id,
        )
        .toList();

    expect(ids.toSet(), hasLength(ids.length));
  });
}
