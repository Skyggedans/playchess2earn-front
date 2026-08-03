import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/reputation_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

void main() {
  test('reputation model maps score, band and trend, decoding timestamps', () {
    const model = ReputationModel(
      score: 85,
      band: ReputationModelBand.GOOD,
      trend: [
        ReputationTrendPointModel(at: 1700000000000, score: 84),
        ReputationTrendPointModel(at: 1700100000000, score: 85),
      ],
    );

    final entity = reputationModelToEntity(model);

    expect(entity.score, 85);
    expect(entity.band, ReputationBand.good);
    expect(entity.trend.length, 2);
    expect(entity.trend.first.score, 84);
    expect(
      entity.trend.first.at,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
  });

  // The band used to be received and thrown away, with the client re-deriving
  // its own. This is the test that proves it is consumed off the wire.
  test('every wire band decodes to its entity band', () {
    const pairs = {
      ReputationModelBand.EXCELLENT: ReputationBand.excellent,
      ReputationModelBand.GOOD: ReputationBand.good,
      ReputationModelBand.WARNING: ReputationBand.warning,
      ReputationModelBand.RESTRICTED: ReputationBand.restricted,
      ReputationModelBand.SUSPENDED: ReputationBand.suspended,
    };

    for (final MapEntry(key: wire, value: expected) in pairs.entries) {
      final entity = reputationModelToEntity(
        ReputationModel(score: 25, band: wire, trend: const []),
      );

      expect(entity.band, expected, reason: 'wire band $wire');
    }
  });

  test('auto event decodes its source and timestamp, keeping nulls', () {
    const model = ReputationEventModel(
      id: 4,
      delta: -3,
      reason: 'Left a game without resigning',
      source: ReputationEventModelSource.AUTO,
      createdAt: 1700000000000,
    );

    final entity = reputationEventModelToEntity(model);

    expect(entity.delta, -3);
    expect(entity.source, ReputationSource.auto);
    expect(
      entity.createdAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(entity.caseId, isNull);
    expect(entity.gameId, isNull);
  });

  test('tribunal event keeps its case id', () {
    const model = ReputationEventModel(
      id: 8,
      delta: -5,
      reason: 'Chat abuse confirmed by Tribunal',
      source: ReputationEventModelSource.TRIBUNAL,
      caseId: 1482,
      createdAt: 1700000000000,
    );

    final entity = reputationEventModelToEntity(model);

    expect(entity.source, ReputationSource.tribunal);
    expect(entity.caseId, 1482);
  });
}
