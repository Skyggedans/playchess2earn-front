import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

/// Top-level so the converter list can stay `const`.
///
/// An unrecognised value maps to `unknown` rather than throwing: the server
/// growing a limit or a payout state must not blank the whole screen for a
/// client that has not shipped yet.
ResponsibleLimitField limitFieldFromModel(ResponsibleModelLimitField source) =>
    switch (source) {
      .DEPOSIT_DAILY => .depositDaily,
      .DEPOSIT_WEEKLY => .depositWeekly,
      .DEPOSIT_MONTHLY => .depositMonthly,
      .STAKE_PER_GAME => .stakePerGame,
      .LOSS_DAILY => .lossDaily,
      .LOSS_WEEKLY => .lossWeekly,
      .UNKNOWN => .unknown,
    };

ResponsibleBreakKind breakKindFromModel(ResponsibleModelBreakKind source) =>
    switch (source) {
      .TIMEOUT => .timeout,
      .SELF_EXCLUSION => .selfExclusion,
      .UNKNOWN => .unknown,
    };

ResponsibleBreakPayoutState payoutStateFromModel(
  ResponsibleModelPayoutState source,
) => switch (source) {
  .PENDING => .pending,
  .FILED => .filed,
  .NO_DESTINATION => .noDestination,
  .BELOW_MINIMUM => .belowMinimum,
  .NOTHING_TO_PAY => .nothingToPay,
  .UNKNOWN => .unknown,
};

/// The wire name a limit field goes back out under.
extension ResponsibleLimitFieldWire on ResponsibleLimitField {
  String get wireName => switch (this) {
    .depositDaily => 'DEPOSIT_DAILY',
    .depositWeekly => 'DEPOSIT_WEEKLY',
    .depositMonthly => 'DEPOSIT_MONTHLY',
    .stakePerGame => 'STAKE_PER_GAME',
    .lossDaily => 'LOSS_DAILY',
    .lossWeekly => 'LOSS_WEEKLY',
    .unknown => 'UNKNOWN',
  };
}

extension ResponsibleBreakKindWire on ResponsibleBreakKind {
  String get wireName => switch (this) {
    .timeout => 'TIMEOUT',
    .selfExclusion => 'SELF_EXCLUSION',
    .unknown => 'UNKNOWN',
  };
}
