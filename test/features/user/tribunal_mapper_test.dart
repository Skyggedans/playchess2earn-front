import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

void main() {
  test('open case decodes its type and epoch closesAt', () {
    const model = TribunalCaseModel(
      id: 1,
      type: .ENGINE_ASSISTANCE,
      title: 'Engine assistance',
      accusedMasked: 'k*****9',
      votesIn: 3,
      votesNeeded: 5,
      closesAt: 1700000000000,
      canReview: true,
      hasVoted: false,
    );

    final entity = tribunalCaseModelToEntity(model);

    expect(entity.type, TribunalCaseType.engineAssistance);
    expect(entity.closesAt, DateTime.fromMillisecondsSinceEpoch(1700000000000));
    expect(entity.canReview, isTrue);
  });

  test(
    'resolved case decodes the evidence and game the lockout screen reads',
    () {
      const model = TribunalResolvedCaseModel(
        id: 1531,
        type: .ENGINE_ASSISTANCE,
        title: 'Engine assistance',
        accused: 'winged004',
        resolvedAt: 1700000000000,
        verdict: .GUILTY,
        penaltySummary: '−40 reputation',
        evidence: 'Average engine match 96% across 4 recent rated games',
        gameId: 'g-4087',
        agree: 4,
        total: 5,
        panel: [],
      );

      final entity = tribunalResolvedCaseModelToEntity(model);

      expect(
        entity.evidence,
        'Average engine match 96% across 4 recent rated games',
      );
      expect(entity.gameId, 'g-4087');
    },
  );

  // An auto-detected engine case links no game and may record no evidence —
  // both must decode cleanly rather than blow up the lockout screen.
  test('resolved case decodes a null evidence and gameId', () {
    const model = TribunalResolvedCaseModel(
      id: 1531,
      type: .ENGINE_ASSISTANCE,
      title: 'Engine assistance',
      accused: 'winged004',
      resolvedAt: 1700000000000,
      verdict: .GUILTY,
      penaltySummary: '−40 reputation',
      agree: 4,
      total: 5,
      panel: [],
    );

    final entity = tribunalResolvedCaseModelToEntity(model);

    expect(entity.evidence, isNull);
    expect(entity.gameId, isNull);
  });

  /// The lockout screen draws the case's game as one row with a Replay link:
  /// who, at what clock, for what stake, and which round to open.
  test('resolved case decodes the game it was about', () {
    final model = TribunalResolvedCaseModel.fromJson(const {
      'id': 1531,
      'type': 'ENGINE_ASSISTANCE',
      'title': 'Engine assistance',
      'accused': 'winged004',
      'resolvedAt': 1700000000000,
      'verdict': 'GUILTY',
      'penaltySummary': '−40 reputation',
      'gameId': 'g-4087',
      'agree': 4,
      'total': 5,
      'panel': <Object>[],
      'game': {
        'gameId': 'g-4087',
        'roundNumber': 2,
        'opponentNickname': 'frosted_bishop',
        'timeBase': 300000,
        'timeIncrement': 0,
        'stake': 10,
        'playedAt': 1699990000000,
      },
    });

    final game = tribunalResolvedCaseModelToEntity(model).game;

    expect(game?.gameId, 'g-4087');
    expect(game?.roundNumber, 2);
    expect(game?.opponentNickname, 'frosted_bishop');
    expect(game?.timeBase, 300000);
    expect(game?.timeIncrement, 0);
    expect(game?.stake, 10.0);
    expect(game?.playedAt, DateTime.fromMillisecondsSinceEpoch(1699990000000));
  });

  /// The server has always sent these; the client dropped them, so a verdict
  /// overturned on appeal looked like one that stood.
  test('resolved case decodes an overturned verdict and its appeal', () {
    final model = TribunalResolvedCaseModel.fromJson(const {
      'id': 1531,
      'type': 'ENGINE_ASSISTANCE',
      'title': 'Engine assistance',
      'accused': 'winged004',
      'resolvedAt': 1700000000000,
      'verdict': 'GUILTY',
      'penaltySummary': '−40 reputation',
      'agree': 4,
      'total': 5,
      'panel': <Object>[],
      'overturnedAt': 1700259200000,
      'overturnedByCaseId': 1600,
    });

    final entity = tribunalResolvedCaseModelToEntity(model);

    expect(
      entity.overturnedAt,
      DateTime.fromMillisecondsSinceEpoch(1700259200000),
    );
    expect(entity.overturnedByCaseId, 1600);
  });

  test('an appeal names the case it appealed', () {
    final model = TribunalResolvedCaseModel.fromJson(const {
      'id': 1600,
      'type': 'ENGINE_ASSISTANCE',
      'title': 'Engine assistance',
      'accused': 'winged004',
      'resolvedAt': 1700259200000,
      'verdict': 'NOT_GUILTY',
      'penaltySummary': 'Verdict overturned',
      'agree': 4,
      'total': 5,
      'panel': <Object>[],
      'appealOfCaseId': 1531,
    });

    final entity = tribunalResolvedCaseModelToEntity(model);

    expect(entity.appealOfCaseId, 1531);
  });

  test('resolved case decodes verdict, panel votes and resolvedAt', () {
    const model = TribunalResolvedCaseModel(
      id: 2,
      type: .CHAT_ABUSE,
      title: 'Chat abuse',
      accused: 'vasilisa_andrevna',
      resolvedAt: 1700000000000,
      verdict: .GUILTY,
      penaltySummary: '−5 reputation',
      agree: 4,
      total: 5,
      panel: [
        TribunalPanelistModel(
          nickname: 'silentrook88',
          accuracyPct: 96,
          vote: .GUILTY,
          rationale: 'Transcript is unambiguous.',
        ),
      ],
    );

    final entity = tribunalResolvedCaseModelToEntity(model);

    expect(entity.verdict, Verdict.guilty);
    expect(
      entity.resolvedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(entity.panel.single.vote, VoteChoice.guilty);
    expect(entity.panel.single.accuracyPct, 96);
  });

  test('moderator status maps its eligibility snapshot', () {
    const model = TribunalModeratorStatusModel(
      isModerator: true,
      accuracyPct: 94,
      reviewedCount: 117,
      eligibility: EligibilityModel(
        reputationHave: 92,
        reputationNeed: 90,
        gamesHave: 4101,
        gamesNeed: 500,
        accountAgeMonthsHave: 60,
        accountAgeMonthsNeed: 6,
        meetsAll: true,
      ),
    );

    final entity = tribunalModeratorStatusModelToEntity(model);

    expect(entity.isModerator, isTrue);
    expect(entity.accuracyPct, 94);
    expect(entity.eligibility.meetsAll, isTrue);
    expect(entity.eligibility.gamesHave, 4101);
  });
}
