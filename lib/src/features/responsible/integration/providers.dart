// The responsible-play feature's cross-feature surface.
//
// Consumers: wallet (the deposit cap), create_game (the stake cap and the loss
// limit), and the app shell (the reality-check host). They read
// [isMoneyPlayBlockedProvider] and [responsibleProvider] from HERE, never from
// the feature's `application/` or `presentation/` directly.
export 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart'
    show
        ResponsibleLimitOutcome,
        isMoneyPlayBlockedProvider,
        moneyPlayPauseProvider,
        responsibleProvider;
export 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart'
    show
        ResponsibleBreak,
        ResponsibleLimit,
        ResponsiblePendingRaise,
        ResponsibleSessionPulse,
        ResponsibleState;
export 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart'
    show
        ResponsibleBreakKind,
        ResponsibleBreakPayoutState,
        ResponsibleLimitField;
