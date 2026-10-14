import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

void main() {
  test('a case with no appeal filed maps to an offer, not a refusal', () {
    const model = AppealStateModel(
      originalCaseId: 1531,
      canAppeal: true,
      minStatementChars: 40,
      appealDeadline: 1700000000000,
    );

    final entity = appealStateModelToEntity(model);

    expect(entity.canAppeal, isTrue);
    expect(entity.blockedBy, isNull);
    expect(entity.hasAppeal, isFalse);
    expect(
      entity.appealDeadline,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    // A backend knob, never a constant on this side: a form demanding a
    // different number than the server enforces refuses people for no reason.
    expect(entity.minStatementChars, 40);
  });

  test('an appeal in review decodes its blind counts and its clock', () {
    const model = AppealStateModel(
      originalCaseId: 1531,
      canAppeal: false,
      blockedBy: .ALREADY_APPEALED,
      minStatementChars: 40,
      appealCaseId: 1600,
      appealStatus: .OPEN,
      appealFiledAt: 1700000000000,
      appealVotesIn: 3,
      appealVotesNeeded: 5,
      appealClosesAt: 1700259200000,
    );

    final entity = appealStateModelToEntity(model);

    expect(entity.hasAppeal, isTrue);
    expect(entity.isInReview, isTrue);
    expect(entity.isDecided, isFalse);
    expect(entity.appealVotesIn, 3);
    expect(entity.appealVotesNeeded, 5);
    expect(
      entity.appealClosesAt,
      DateTime.fromMillisecondsSinceEpoch(1700259200000),
    );
  });

  /// The one inversion in the payload: on an appeal, NOT_GUILTY is the
  /// appellant winning.
  test('a NOT_GUILTY outcome reads as the verdict being overturned', () {
    const model = AppealStateModel(
      originalCaseId: 1531,
      canAppeal: false,
      minStatementChars: 40,
      appealCaseId: 1600,
      appealStatus: .RESOLVED,
      appealOutcome: .NOT_GUILTY,
      overturnedAt: 1700000000000,
    );

    final entity = appealStateModelToEntity(model);

    expect(entity.isDecided, isTrue);
    expect(entity.isUpheld, isTrue);
    expect(
      entity.overturnedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
  });

  test('a GUILTY outcome reads as the verdict standing', () {
    const model = AppealStateModel(
      originalCaseId: 1531,
      canAppeal: false,
      minStatementChars: 40,
      appealCaseId: 1600,
      appealStatus: .RESOLVED,
      appealOutcome: .GUILTY,
    );

    final entity = appealStateModelToEntity(model);

    expect(entity.isDecided, isTrue);
    expect(entity.isUpheld, isFalse);
    expect(entity.overturnedAt, isNull);
  });

  /// The review screen quotes the statement back after a reload, and the money
  /// rails name what the case took and whether it came back. All three are the
  /// server's: nothing on this side remembers them.
  test('the statement and the money the case took ride the appeal state', () {
    final model = AppealStateModel.fromJson(const {
      'originalCaseId': 1531,
      'canAppeal': false,
      'blockedBy': 'ALREADY_APPEALED',
      'minStatementChars': 40,
      'appealCaseId': 1600,
      'appealStatus': 'RESOLVED',
      'appealOutcome': 'NOT_GUILTY',
      'statement': 'These were my King’s Gambit prep lines.',
      // BigDecimal on the wire: a JSON number that may arrive without a
      // fraction.
      'clawedBackAmount': 17,
      'clawbackReturnedAt': 1700000000000,
    });

    final entity = appealStateModelToEntity(model);

    expect(entity.statement, 'These were my King’s Gambit prep lines.');
    expect(entity.clawedBack, 17.0);
    expect(
      entity.clawbackReturnedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
  });

  test('every block reason on the wire decodes', () {
    const wire = {
      AppealBlockReasonModel.NOT_THE_ACCUSED: AppealBlockReason.notTheAccused,
      AppealBlockReasonModel.NOT_RESOLVED: AppealBlockReason.notResolved,
      AppealBlockReasonModel.NOT_GUILTY_VERDICT:
          AppealBlockReason.notGuiltyVerdict,
      AppealBlockReasonModel.WINDOW_CLOSED: AppealBlockReason.windowClosed,
      AppealBlockReasonModel.ALREADY_APPEALED:
          AppealBlockReason.alreadyAppealed,
      AppealBlockReasonModel.IS_AN_APPEAL: AppealBlockReason.isAnAppeal,
    };

    // Exhaustive on purpose: an unmapped value would land the screen on a blank
    // explanation for a refusal it cannot name.
    expect(wire.length, AppealBlockReasonModel.values.length);

    wire.forEach((model, expected) {
      expect(decodeAppealBlockReason(model), expected);
    });
  });

  test('a null deadline survives as null', () {
    const model = AppealStateModel(
      originalCaseId: 1531,
      canAppeal: false,
      blockedBy: .WINDOW_CLOSED,
      minStatementChars: 40,
    );

    final entity = appealStateModelToEntity(model);

    expect(entity.appealDeadline, isNull);
    expect(entity.appealFiledAt, isNull);
    expect(entity.blockedBy, AppealBlockReason.windowClosed);
  });
}
