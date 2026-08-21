import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_mapper.dart';
import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

/// A real response from `GET /user/@me/responsible`, captured verbatim from the
/// running backend on 2026-08-21 rather than written by hand.
///
/// Hand-written fixtures agree with whatever the client expects, which is the
/// one thing a contract test must not do. The details that matter here are the
/// ones nobody would think to invent: Jackson omits every null field, so
/// `capUsd` is simply ABSENT on an unset limit and `usedUsd` is absent on the
/// stake cap; the option ladders carry a trailing `null` meaning "No limit";
/// and timestamps are epoch milliseconds.
const _realPayload =
    '{"limits":[{"field":"DEPOSIT_DAILY","capUsd":100.0,"usedUsd":0,'
    '"remainingUsd":100.0,"resetsAt":1787356800000,"setAt":1787318045732,'
    '"options":[100,250,500,1000,2500,null]},'
    '{"field":"DEPOSIT_WEEKLY","usedUsd":0,"resetsAt":1787529600000,'
    '"options":[250,500,1500,2500,5000,null]},'
    '{"field":"DEPOSIT_MONTHLY","usedUsd":0,"resetsAt":1788220800000,'
    '"options":[1000,2500,4000,10000,null]},'
    '{"field":"STAKE_PER_GAME","capUsd":10.0,"setAt":1787318063573,'
    '"options":[5,10,25,50,100,250,null]},'
    '{"field":"LOSS_DAILY","usedUsd":0,"resetsAt":1787356800000,'
    '"options":[25,50,100,250,null]},'
    '{"field":"LOSS_WEEKLY","usedUsd":0,"resetsAt":1787529600000,'
    '"options":[100,200,500,1000,null]}],'
    '"realityCheckOptions":[30,60,120],"timeoutDays":[1,7,30],'
    '"selfExclusionMonths":[6,12],'
    '"activeBreak":{"kind":"SELF_EXCLUSION","startedAt":1787318167490,'
    '"endsAt":1803215767490,"reopenableFrom":1800623767490,'
    '"payoutState":"NO_DESTINATION"},"lossLimitsAdvisory":true}';

void main() {
  final state = responsibleStatusModelToState(
    ResponsibleStatusModel.fromJson(
      jsonDecode(_realPayload) as Map<String, dynamic>,
    ),
  );

  test('a real payload decodes into all six limits, in the server order', () {
    expect(state.limits.map((limit) => limit.field), [
      ResponsibleLimitField.depositDaily,
      ResponsibleLimitField.depositWeekly,
      ResponsibleLimitField.depositMonthly,
      ResponsibleLimitField.stakePerGame,
      ResponsibleLimitField.lossDaily,
      ResponsibleLimitField.lossWeekly,
    ]);
  });

  test('an omitted capUsd reads as No limit, not as a broken payload', () {
    expect(state.limitFor(.depositWeekly)!.capUsd, isNull);
    expect(state.limitFor(.depositDaily)!.capUsd, 100);
  });

  test('the stake cap carries no usage, so no bar is drawn for it', () {
    expect(state.limitFor(.stakePerGame)!.usedUsd, isNull);
    expect(state.limitFor(.stakePerGame)!.usage, isNull);
    expect(state.stakeCapUsd, 10);
  });

  test('each ladder ends in No limit', () {
    for (final limit in state.limits) {
      expect(limit.options, isNotEmpty, reason: limit.field.name);
      expect(limit.options.last, isNull, reason: limit.field.name);
    }
  });

  test('timestamps arrive as epoch milliseconds', () {
    expect(
      state.limitFor(.depositDaily)!.resetsAt,
      DateTime.fromMillisecondsSinceEpoch(1787356800000),
    );
    expect(
      state.limitFor(.depositDaily)!.setAt,
      DateTime.fromMillisecondsSinceEpoch(1787318045732),
    );
  });

  test('the break decodes with the outcome the design never drew', () {
    final activeBreak = state.activeBreak!;

    expect(activeBreak.kind, ResponsibleBreakKind.selfExclusion);
    expect(activeBreak.payoutState, ResponsibleBreakPayoutState.noDestination);
    expect(activeBreak.isPermanent, isFalse);
    expect(activeBreak.reopenableFrom, isNotNull);
    // No amount and no withdrawal id: nothing was sent, and the panel must say
    // "held", not "returned".
    expect(activeBreak.payoutAmountUsd, isNull);
    expect(activeBreak.payoutWithdrawalId, isNull);
    expect(state.isMoneyPlayBlocked, isTrue);
  });

  test('the advisory flag survives its rename across the wire', () {
    // `lossLimitsAdvisory` on the wire, `isLossLimitAdvisory` in the entity.
    expect(state.isLossLimitAdvisory, isTrue);
  });

  test(
    'an offered reality-check interval the player has not chosen is null',
    () {
      expect(state.realityCheckMinutes, isNull);
      expect(state.realityCheckOptions, [30, 60, 120]);
      expect(state.timeoutDays, [1, 7, 30]);
      expect(state.selfExclusionMonths, [6, 12]);
    },
  );
}
