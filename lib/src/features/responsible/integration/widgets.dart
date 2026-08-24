// The widgets that draw a limit where it bites.
//
// Consumers: wallet (the deposit dialog) and create_game (the stake field, the
// loss-limit takeover and the break takeover). Each takes plain figures rather than a feature's
// entity, so nothing here has to know what a deposit address or a lobby game is.
export 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_deposit_limit_panels.dart'
    show RgDepositOverBanner, RgDepositReachedPanel, RgDepositUsage;
export 'package:playchess2earn/src/features/responsible/presentation/reality_check_host.dart'
    show RealityCheckHost;
export 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_break_takeover.dart'
    show RgBreakTakeover;
export 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_stake_limit_panels.dart'
    show RgLossTakeover, RgStakeCapNotice;
export 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart'
    show RgNoticeBox, RgNoticeTone, RgUsageBar;
