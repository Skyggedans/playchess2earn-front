import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_mapper.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// The wire shapes phases 4-6 added, decoded the way the server sends them.
///
/// The claim, the quiz and the consent all carry something that would be a
/// real defect if it survived the trip wrong: an answer key that must arrive
/// absent, a reward that is a code rather than an amount, and a withdrawal
/// date that must stay absent rather than becoming "now".
void main() {
  test('a served quiz arrives without its answer key', () {
    // Absent, not null-in-a-field-we-ignore: the server omits `correctIndex`
    // on everything a player receives, and a client that defaulted it to 0
    // would hand out the first option as the answer.
    final attempt = quizAttemptModelToEntity(
      QuizAttemptModel.fromJson(
        jsonDecode('''
        {
          "missionId": 10,
          "title": "About Nordwing",
          "passScore": 2,
          "questions": [
            {"prompt": "Where does it fly?", "options": ["Nowhere", "Scandinavia"]},
            {"prompt": "What does it sponsor?", "options": ["Chess", "Curling"]}
          ]
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(attempt.title, 'About Nordwing');
    expect(attempt.passScore, 2);
    expect(attempt.questions, hasLength(2));
    expect(
      attempt.questions.every((question) => question.correctIndex == null),
      isTrue,
    );
  });

  test("the brand's own copy keeps the key", () {
    final quiz = sponsorQuizModelToEntity(
      SponsorQuizModel.fromJson(
        jsonDecode('''
        {
          "missionId": 10,
          "title": "About Nordwing",
          "status": "PENDING_REVIEW",
          "passScore": 1,
          "editable": false,
          "reviewNote": null,
          "questions": [
            {
              "prompt": "Where does it fly?",
              "options": ["Nowhere", "Scandinavia"],
              "correctIndex": 1
            }
          ],
          "codesLeft": 48,
          "codesTotal": 50
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(quiz.status, SponsorQuizStatus.pendingReview);
    expect(quiz.isEditable, isFalse);
    expect(quiz.questions.single.correctIndex, 1);
    expect(quiz.codesLeft, 48);
  });

  test('a quiz status this build predates reads as unknown, not as live', () {
    // The cautious read. A state we do not recognise must never be treated as
    // approved, or an unread quiz reaches players on the strength of a typo.
    final quiz = sponsorQuizModelToEntity(
      SponsorQuizModel.fromJson(
        jsonDecode('{"missionId": 10, "status": "SOMETHING_NEW"}')
            as Map<String, dynamic>,
      ),
    );

    expect(quiz.status, SponsorQuizStatus.unknown);
    expect(quiz.status.isLive, isFalse);
  });

  test('a code claim carries its code and no money', () {
    final claim = missionClaimModelToEntity(
      MissionClaimModel.fromJson(
        jsonDecode('''
        {
          "claimId": 7,
          "missionId": 10,
          "template": "BRAND_QUIZ",
          "category": "BRAND",
          "state": "PAID",
          "progress": 1,
          "threshold": 1,
          "rewardType": "PROMO_CODE",
          "rewardAmount": 0,
          "fundLeft": 0,
          "fundTotal": 0,
          "exhausted": false,
          "rewardCode": "NORDWING-7X2",
          "needsQuiz": true,
          "needsConsent": false
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(claim.template, MissionTemplateKind.brandQuiz);
    expect(claim.rewardType.isCode, isTrue);
    expect(claim.rewardCode, 'NORDWING-7X2');
    expect(claim.needsQuiz, isTrue);
  });

  test('credited is read off the claim and is false when it is absent', () {
    MissionClaim read(String extra) => missionClaimModelToEntity(
      MissionClaimModel.fromJson(
        jsonDecode(
              '{"claimId": 7, "missionId": 10, "template": "FINISH_EVENT", '
              '"state": "PAID", "rewardType": "CASH", "rewardAmount": 2$extra}',
            )
            as Map<String, dynamic>,
      ),
    );

    expect(read(', "credited": true').credited, isTrue);
    expect(read(', "credited": false').credited, isFalse);
    expect(read('').credited, isFalse);
  });

  test('a watch claim maps to the audience template', () {
    final claim = missionClaimModelToEntity(
      MissionClaimModel.fromJson(
        jsonDecode('''
        {
          "claimId": 8,
          "missionId": 11,
          "template": "WATCH_MINUTES",
          "category": "AUDIENCE",
          "state": "ACTIVE",
          "progress": 4,
          "threshold": 10,
          "rewardAmount": 2
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(claim.template, MissionTemplateKind.watchMinutes);
    expect(claim.category, 'AUDIENCE');
    expect(claim.progress, 4);
    // Absent on the wire, and cash by default rather than a code.
    expect(claim.rewardType, MissionRewardKind.cash);
    expect(claim.rewardCode, isNull);
  });

  test('a live consent has no withdrawal date', () {
    final consent = sponsorConsentModelToEntity(
      SponsorConsentModel.fromJson(
        jsonDecode('''
        {
          "id": 4,
          "sponsorSlug": "nordwing",
          "sponsorName": "NORDWING",
          "purpose": "NEWSLETTER",
          "shares": "email,nickname",
          "text": "NORDWING would like to send you its newsletter.",
          "textVersion": "2026-08-24",
          "grantedAt": 1787500000000
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(consent.sponsorName, 'NORDWING');
    expect(consent.shares, 'email,nickname');
    expect(consent.textVersion, '2026-08-24');
    expect(consent.grantedAt, isNotNull);
    // The field the whole record turns on. An omitted key must not become a
    // date, or a live consent would read as withdrawn.
    expect(consent.withdrawnAt, isNull);
  });

  test('a withdrawn consent keeps its wording and its dates', () {
    final consent = sponsorConsentModelToEntity(
      SponsorConsentModel.fromJson(
        jsonDecode('''
        {
          "id": 4,
          "purpose": "NEWSLETTER",
          "shares": "email,nickname",
          "text": "NORDWING would like to send you its newsletter.",
          "textVersion": "2026-08-24",
          "grantedAt": 1787500000000,
          "withdrawnAt": 1787600000000
        }
        ''')
            as Map<String, dynamic>,
      ),
    );

    expect(consent.text, contains('newsletter'));
    expect(consent.grantedAt, isNotNull);
    expect(consent.withdrawnAt, isNotNull);
  });

  test(
    'the catalog says which templates buy a pool and which wait for a read',
    () {
      final option = missionTemplateModelToEntity(
        SponsorMissionTemplateModel.fromJson(
          jsonDecode('''
        {
          "template": "BRAND_QUIZ",
          "category": "BRAND",
          "integrity": "OFF_BOARD",
          "verify": "SERVER",
          "eventScoped": false,
          "defaultThreshold": 1,
          "thresholdSettable": false,
          "available": true,
          "paysCode": true,
          "needsReview": true
        }
        ''')
              as Map<String, dynamic>,
        ),
      );

      expect(option.template, MissionTemplateKind.brandQuiz);
      expect(option.paysCode, isTrue);
      expect(option.needsReview, isTrue);
    },
  );
}
