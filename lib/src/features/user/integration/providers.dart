// User state exposed for cross-feature composition.
// Consumer: the wallet's Balance tab, whose fourth cell is the referral balance
// the Referrals tab leads with.
export 'package:playchess2earn/src/features/user/application/referral_provider.dart'
    show referralSummaryProvider;
export 'package:playchess2earn/src/features/user/domain/entities/referral.dart'
    show ReferralSummary;
