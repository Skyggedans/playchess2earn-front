import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';

/// What an event's missions have paid, as `GET /missions/summary` sends it.
///
/// The line on the tournament page quotes these figures to the public, so the
/// trip from wire to screen must neither invent a total nor lose the closed
/// flag the server owns.
void main() {
  test('the summary arrives as the server counted it', () {
    final model = MissionPayoutSummaryModel.fromJson(
      jsonDecode(
            '{"claimedToday": 3, "paidToday": 150, "paidTotal": 1250.5, '
            '"players": 42, "closed": true}',
          )
          as Map<String, dynamic>,
    );

    expect(model.claimedToday, 3);
    expect(model.paidToday, 150);
    expect(model.paidTotal, 1250.5);
    expect(model.players, 42);
    expect(model.closed, isTrue);
  });

  test('an absent closed flag reads as still open', () {
    final model = MissionPayoutSummaryModel.fromJson(
      jsonDecode('{"paidTotal": 0, "players": 0}') as Map<String, dynamic>,
    );

    expect(model.closed, isFalse);
    expect(model.paidTotal, 0);
  });

  test(
    'the repository asks for the tournament and returns the entity',
    () async {
      final api = _Api();
      final repository = SponsorRepositoryImpl(
        api: api,
        brandApi: _BrandApi(),
        missionApi: _MissionApi(),
      );

      final summary = await repository.missionPayoutSummary('tourney000001');

      expect(api.asked, ['tourney000001']);
      expect(summary.paidToday, 150);
      expect(summary.paidTotal, 1250.5);
      expect(summary.players, 42);
      expect(summary.isClosed, isFalse);
    },
  );
}

class _Api extends Fake implements SponsorApi {
  final List<String> asked = [];

  @override
  Future<MissionPayoutSummaryModel> missionPayoutSummary({
    required String tournamentId,
    CancelToken? cancelToken,
  }) async {
    asked.add(tournamentId);

    return const MissionPayoutSummaryModel(
      claimedToday: 3,
      paidToday: 150,
      paidTotal: 1250.5,
      players: 42,
    );
  }
}

class _BrandApi extends Fake implements BrandApi {}

class _MissionApi extends Fake implements MissionApi {}
