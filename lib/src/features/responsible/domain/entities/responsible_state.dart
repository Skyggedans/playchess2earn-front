import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';

part 'responsible_state.freezed.dart';

/// A raise still inside its 24 hours.
@Freezed(toJson: false, fromJson: false)
abstract class ResponsiblePendingRaise with _$ResponsiblePendingRaise {
  const factory ResponsiblePendingRaise({
    /// Null = the raise is to "No limit".
    double? toUsd,
    required DateTime effectiveAt,
  }) = _ResponsiblePendingRaise;
}

/// One limit, and everything the card draws about it.
@Freezed(toJson: false, fromJson: false)
abstract class ResponsibleLimit with _$ResponsibleLimit {
  const factory ResponsibleLimit({
    required ResponsibleLimitField field,

    /// Null = No limit. Not "unset" — every limit starts here.
    double? capUsd,

    /// Null for the stake cap: a per-game limit has no window to fill.
    double? usedUsd,
    double? remainingUsd,

    /// When the window resets. The client counts down to this rather than
    /// trusting a duration the server measured a request ago.
    DateTime? resetsAt,
    DateTime? setAt,
    ResponsiblePendingRaise? pending,

    /// The values on offer, server-driven. A null entry is "No limit".
    @Default(<double?>[]) List<double?> options,
  }) = _ResponsibleLimit;

  const ResponsibleLimit._();

  /// How full the window is, or null when there is nothing to fill.
  double? get usage {
    final cap = capUsd;
    final used = usedUsd;

    if (cap == null || used == null || cap <= 0) return null;

    return (used / cap).clamp(0.0, 1.0);
  }

  /// The bar turns red near the top, before the limit actually bites.
  bool get isNearlyUsedUp => (usage ?? 0) >= 0.85;
}

/// The pause in force, if any.
@Freezed(toJson: false, fromJson: false)
abstract class ResponsibleBreak with _$ResponsibleBreak {
  const factory ResponsibleBreak({
    required ResponsibleBreakKind kind,
    required DateTime startedAt,

    /// Null = permanent. Only a self-exclusion may be permanent.
    DateTime? endsAt,

    /// When coming back may first be asked for; null when there is no way back.
    DateTime? reopenableFrom,
    DateTime? reopenRequestedAt,
    DateTime? reopenEffectiveAt,
    ResponsibleBreakPayoutState? payoutState,
    double? payoutAmountUsd,
    int? payoutWithdrawalId,
  }) = _ResponsibleBreak;

  const ResponsibleBreak._();

  bool get isSelfExclusion => kind == .selfExclusion;

  bool get isPermanent => endsAt == null;

  /// Whether the player may ask to reopen right now.
  bool get canRequestReopen {
    final from = reopenableFrom;

    return isSelfExclusion &&
        from != null &&
        reopenRequestedAt == null &&
        !DateTime.now().isBefore(from);
  }
}

/// Everything the responsible-play screen reads, in one payload.
///
/// Limits and the break travel together on purpose: drawn from two requests,
/// the timeout banner and the cards could disagree about whether a pause is on.
@Freezed(toJson: false, fromJson: false)
abstract class ResponsibleState with _$ResponsibleState {
  const factory ResponsibleState({
    @Default(<ResponsibleLimit>[]) List<ResponsibleLimit> limits,

    /// Null = the reminder is off.
    int? realityCheckMinutes,
    @Default(<int>[]) List<int> realityCheckOptions,
    @Default(<int>[]) List<int> timeoutDays,
    @Default(<int>[]) List<int> selfExclusionMonths,
    ResponsibleBreak? activeBreak,

    /// True when the ledger a loss limit is measured over is not being written,
    /// so the limit cannot fire. The screen says so rather than promising an
    /// enforcement that is not happening.
    @Default(false) bool isLossLimitAdvisory,

    /// A per-game ceiling the platform imposes because of the account's
    /// reputation band, or null when none applies.
    ///
    /// Kept apart from [limits] on purpose: those are the player's own and the
    /// responsible-play screen lets them be edited, and a cap they cannot move
    /// must not appear among them.
    double? platformStakeCapUsd,
  }) = _ResponsibleState;

  const ResponsibleState._();

  ResponsibleLimit? limitFor(ResponsibleLimitField field) =>
      limits.where((limit) => limit.field == field).firstOrNull;

  /// The per-game stake cap actually in force — the lower of the player's own
  /// and the one their reputation band imposes, or null when neither applies.
  ///
  /// One number, because the staking form has one field to constrain and the
  /// player has one ceiling. Which of the two is binding is [isStakeCapPlatform]'s
  /// question, and only the copy needs to care.
  double? get stakeCapUsd {
    final own = limitFor(.stakePerGame)?.capUsd;
    final platform = platformStakeCapUsd;

    if (own == null) return platform;
    if (platform == null) return own;

    return own < platform ? own : platform;
  }

  /// Whether the binding cap is the platform's rather than the player's own.
  ///
  /// The two need different copy: "the limit you set" is something they can go
  /// and change, and "your reputation caps this" is not.
  bool get isStakeCapPlatform {
    final platform = platformStakeCapUsd;

    if (platform == null) return false;

    final own = limitFor(.stakePerGame)?.capUsd;

    return own == null || platform <= own;
  }

  /// The loss limit that has actually been reached, if any.
  ///
  /// Daily and weekly can both bite; the one that resets SOONEST is the one
  /// worth naming, because it is the one the player gets back from first.
  ResponsibleLimit? get reachedLossLimit {
    final reached = limits
        .where(
          (limit) =>
              limit.field.isLoss &&
              limit.capUsd != null &&
              (limit.remainingUsd ?? 0) <= 0,
        )
        .toList();

    if (reached.isEmpty) return null;

    reached.sort((a, b) {
      final left = a.resetsAt;
      final right = b.resetsAt;

      if (left == null || right == null) return 0;

      return left.compareTo(right);
    });

    return reached.first;
  }

  /// The money side is closed while any break is in force.
  bool get isMoneyPlayBlocked => activeBreak != null;
}

/// The three numbers the reality-check reminder prints.
@Freezed(toJson: false, fromJson: false)
abstract class ResponsibleSessionPulse with _$ResponsibleSessionPulse {
  const factory ResponsibleSessionPulse({
    required DateTime since,
    required int moneyGames,

    /// Signed. Negative is down.
    required double netResultUsd,
  }) = _ResponsibleSessionPulse;
}
