// Brand state exposed for cross-feature composition.
// Consumers: the tournament page's sponsor card, which quotes what the event's
// missions have paid; and the tournament create wizard, which offers the
// organizer's brands as the funder of a sponsored event — and, for a brand the organizer may
// edit, writes an accent picked in the wizard back to that brand's kit; when
// the server answers that the named campaign is gone, it reads the brand's
// campaigns again. The profile's sponsor card reads the brand's public page —
// its headline numbers, the event live now and the latest finished ones.
export 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart'
    show
        brandCampaignsProvider,
        missionPayoutSummaryProvider,
        myBrandsProvider,
        sponsorPageProvider,
        updateBrandUseCaseProvider;
export 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart'
    show
        BrandSummary,
        MissionPayoutSummary,
        SponsorEvent,
        SponsorProfile,
        SponsorStats;
export 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart'
    show SponsorStatus;
export 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart'
    show BrandEdit;
