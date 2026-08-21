import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_enum_converters.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_mapper.dart';
import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

ResponsibleStatusModel _status(Map<String, dynamic> json) =>
    ResponsibleStatusModel.fromJson({
      'limits': const <Map<String, dynamic>>[],
      'realityCheckOptions': const [30, 60, 120],
      'timeoutDays': const [1, 7, 30],
      'selfExclusionMonths': const [6, 12],
      'lossLimitsAdvisory': false,
      ...json,
    });

void main() {
  test('a cap the server left out is No limit, not a missing value', () {
    final state = responsibleStatusModelToState(
      _status({
        'limits': [
          {
            'field': 'DEPOSIT_DAILY',
            'usedUsd': 0,
            'options': [100, null],
          },
        ],
      }),
    );

    expect(state.limits.single.capUsd, isNull);
    expect(state.limits.single.options, [100.0, null]);
  });

  test('a limit under way carries its window and the day it was set', () {
    final setAt = DateTime(2026, 6, 2, 9, 30);
    final resetsAt = DateTime(2026, 8, 22);

    final state = responsibleStatusModelToState(
      _status({
        'limits': [
          {
            'field': 'DEPOSIT_DAILY',
            'capUsd': 500,
            'usedUsd': 450,
            'remainingUsd': 50,
            'resetsAt': resetsAt.millisecondsSinceEpoch,
            'setAt': setAt.millisecondsSinceEpoch,
            'options': [500, null],
          },
        ],
      }),
    );

    final limit = state.limits.single;

    expect(limit.capUsd, 500);
    expect(limit.resetsAt, resetsAt);
    expect(limit.setAt, setAt);
    expect(limit.usage, closeTo(0.9, 0.001));
    expect(limit.isNearlyUsedUp, isTrue);
  });

  test('a limit this build does not know maps to unknown, not a crash', () {
    final state = responsibleStatusModelToState(
      _status({
        'limits': [
          {'field': 'SOMETHING_NEW', 'options': <double?>[]},
        ],
      }),
    );

    expect(state.limits.single.field, ResponsibleLimitField.unknown);
  });

  test('a pending raise to No limit keeps its date and loses its amount', () {
    final effectiveAt = DateTime(2026, 6, 14, 14, 5);

    final state = responsibleStatusModelToState(
      _status({
        'limits': [
          {
            'field': 'STAKE_PER_GAME',
            'capUsd': 25,
            'options': [25, null],
            'pending': {'effectiveAt': effectiveAt.millisecondsSinceEpoch},
          },
        ],
      }),
    );

    final pending = state.limits.single.pending!;

    expect(pending.toUsd, isNull);
    expect(pending.effectiveAt, effectiveAt);
  });

  test('a break carries its kind, its term and what became of the balance', () {
    final startedAt = DateTime(2026, 6, 13);
    final endsAt = DateTime(2027, 6, 13);

    final state = responsibleStatusModelToState(
      _status({
        'activeBreak': {
          'kind': 'SELF_EXCLUSION',
          'startedAt': startedAt.millisecondsSinceEpoch,
          'endsAt': endsAt.millisecondsSinceEpoch,
          'reopenableFrom': endsAt
              .subtract(const Duration(days: 30))
              .millisecondsSinceEpoch,
          'payoutState': 'FILED',
          'payoutAmountUsd': 10,
          'payoutWithdrawalId': 99,
        },
      }),
    );

    final activeBreak = state.activeBreak!;

    expect(activeBreak.kind, ResponsibleBreakKind.selfExclusion);
    expect(activeBreak.startedAt, startedAt);
    expect(activeBreak.endsAt, endsAt);
    expect(activeBreak.payoutState, ResponsibleBreakPayoutState.filed);
    expect(activeBreak.payoutAmountUsd, 10);
    expect(activeBreak.isPermanent, isFalse);
    expect(state.isMoneyPlayBlocked, isTrue);
  });

  test('a permanent exclusion has no end and no way back', () {
    final state = responsibleStatusModelToState(
      _status({
        'activeBreak': {
          'kind': 'SELF_EXCLUSION',
          'startedAt': DateTime(2026, 6, 13).millisecondsSinceEpoch,
        },
      }),
    );

    final activeBreak = state.activeBreak!;

    expect(activeBreak.isPermanent, isTrue);
    expect(activeBreak.reopenableFrom, isNull);
    expect(activeBreak.canRequestReopen, isFalse);
  });

  test('an unknown break kind maps to unknown rather than throwing', () {
    final state = responsibleStatusModelToState(
      _status({
        'activeBreak': {
          'kind': 'SABBATICAL',
          'startedAt': DateTime(2026, 6, 13).millisecondsSinceEpoch,
        },
      }),
    );

    expect(state.activeBreak!.kind, ResponsibleBreakKind.unknown);
  });

  test('the advisory flag is renamed, not dropped', () {
    final state = responsibleStatusModelToState(
      _status({'lossLimitsAdvisory': true}),
    );

    expect(state.isLossLimitAdvisory, isTrue);
  });

  test('the session pulse carries the moment it was measured from', () {
    final since = DateTime(2026, 8, 21, 11);

    final pulse = responsibleSessionPulseModelToEntity(
      ResponsibleSessionPulseModel.fromJson({
        'sinceEpochMs': since.millisecondsSinceEpoch,
        'moneyGames': 14,
        'netResultUsd': -12.5,
      }),
    );

    expect(pulse.since, since);
    expect(pulse.moneyGames, 14);
    expect(pulse.netResultUsd, -12.5);
  });

  test('every limit field has a wire name the server will recognise', () {
    // Pinned: a field whose wire name drifts silently stops saving.
    expect(ResponsibleLimitField.depositDaily.wireName, 'DEPOSIT_DAILY');
    expect(ResponsibleLimitField.stakePerGame.wireName, 'STAKE_PER_GAME');
    expect(ResponsibleLimitField.lossWeekly.wireName, 'LOSS_WEEKLY');
    expect(ResponsibleBreakKind.selfExclusion.wireName, 'SELF_EXCLUSION');
  });
}
