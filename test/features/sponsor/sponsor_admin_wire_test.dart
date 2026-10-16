import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// `quizStatus` rides on the mission row so the cabinet needs no extra call.
/// The server omits null fields, so "absent" has to mean "not a quiz mission",
/// and a status this build predates must not read as any of the four it knows.
void main() {
  SponsorMissionModel mission(String fields) => SponsorMissionModel.fromJson(
    jsonDecode('{"id": 1, "template": "BRAND_QUIZ", "status": "DRAFT"$fields}')
        as Map<String, dynamic>,
  );

  test('a quiz mission carries the status of its quiz', () {
    final row = sponsorMissionModelToEntity(
      mission(', "quizStatus": "PENDING_REVIEW"'),
    );

    expect(row.quizStatus, SponsorQuizStatus.pendingReview);
  });

  test('a mission with no quiz has no quiz status', () {
    final row = sponsorMissionModelToEntity(mission(''));

    expect(row.quizStatus, isNull);
  });

  test('a status from a newer server reads as unknown, not as a known one', () {
    final row = sponsorMissionModelToEntity(
      mission(', "quizStatus": "ARCHIVED"'),
    );

    expect(row.quizStatus, SponsorQuizStatus.unknown);
  });

  test('a pending brand with no submission time maps to a null date', () {
    final brand = sponsorPendingBrandModelToEntity(
      SponsorPendingBrandModel.fromJson(
        jsonDecode('{"slug": "skybet", "name": "SKYBET", "members": 3}')
            as Map<String, dynamic>,
      ),
    );

    expect(brand.submittedAt, isNull);
    expect(brand.members, 3);
  });
}
