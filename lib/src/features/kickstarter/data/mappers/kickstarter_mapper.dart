import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/kickstarter/data/mappers/kickstarter_converters.dart';
import 'package:playchess2earn/src/features/kickstarter/data/models/kickstarter_models.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

import 'kickstarter_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<CreatorPlatformModel, CreatorPlatformEntry>(),
    MapType<CreatorPlatformEntry, CreatorPlatformModel>(),
    MapType<CreatorApplication, CreatorApplicationModel>(),
    MapType<CreatorPublicationModel, CreatorPublication>(),
    MapType<CreatorDashboardModel, CreatorDashboard>(),
    MapType<AdminCreatorModel, AdminCreator>(),
    MapType<TagFunnelModel, TagFunnel>(),
    MapType<CreatorFunnelRowModel, CreatorFunnelRow>(),
    MapType<TagResultModel, KickstarterTagResult>(),
    MapType<KickstarterTagResult, TagResultModel>(),
    MapType<CreatorShareModel, CreatorShare>(),
    MapType<CreatorPoolModel, CreatorPool>(),
    MapType<CreatorPayoutModel, CreatorPayout>(),
    MapType<KickstarterCampaignModel, KickstarterCampaign>(),
    MapType<KickstarterCampaign, KickstarterCampaignModel>(),
    MapType<KickstarterFaqItemModel, KickstarterFaqItem>(),
    MapType<KickstarterTierModel, KickstarterTier>(),
    MapType<KickstarterPollModel, KickstarterPoll>(),
    MapType<KickstarterLandingModel, KickstarterLanding>(),
    MapType<KickstarterContentModel, KickstarterContent>(),
    MapType<KickstarterContent, KickstarterContentModel>(),
    MapType<BackerBadgeModel, BackerBadgeInfo>(),
    MapType<MyBackerModel, MyBacker>(),
    MapType<BackerWallEntryModel, BackerWallEntry>(),
    MapType<BackerWallModel, BackerWall>(),
    MapType<AdminBackerModel, AdminBacker>(),
    MapType<BadgeTierModel, BackerBadgeTierEntry>(),
    MapType<BackerBadgeTierEntry, BadgeTierModel>(),
  ],
  converters: [
    TypeConverter<String, CreatorPlatform>(platformFromWire),
    TypeConverter<CreatorPlatform, String>(platformToWire),
    TypeConverter<String, CreatorStatus>(creatorStatusFromWire),
    TypeConverter<String, KickstarterCampaignStatus>(campaignStatusFromWire),
    TypeConverter<KickstarterCampaignStatus, String>(campaignStatusToWire),
    TypeConverter<String, CreatorPayoutStatus>(payoutStatusFromWire),
    TypeConverter<String, CreatorActivityFlag>(flagFromWire),
    TypeConverter<String, DateTime>(dateFromWire),
    TypeConverter<int?, DateTime?>(epochToDateTimeOrNull),
  ],
)
class KickstarterMapper extends $KickstarterMapper {}

final _mapper = KickstarterMapper();

CreatorApplicationModel creatorApplicationToModel(CreatorApplication source) =>
    _mapper.convert<CreatorApplication, CreatorApplicationModel>(source);

CreatorPublication creatorPublicationToEntity(CreatorPublicationModel source) =>
    _mapper.convert<CreatorPublicationModel, CreatorPublication>(source);

CreatorDashboard creatorDashboardToEntity(CreatorDashboardModel source) =>
    _mapper.convert<CreatorDashboardModel, CreatorDashboard>(source);

AdminCreator adminCreatorToEntity(AdminCreatorModel source) =>
    _mapper.convert<AdminCreatorModel, AdminCreator>(source);

CreatorFunnelRow creatorFunnelRowToEntity(CreatorFunnelRowModel source) =>
    _mapper.convert<CreatorFunnelRowModel, CreatorFunnelRow>(source);

KickstarterTagResult tagResultToEntity(TagResultModel source) =>
    _mapper.convert<TagResultModel, KickstarterTagResult>(source);

TagResultModel tagResultToModel(KickstarterTagResult source) =>
    _mapper.convert<KickstarterTagResult, TagResultModel>(source);

CreatorPool creatorPoolToEntity(CreatorPoolModel source) =>
    _mapper.convert<CreatorPoolModel, CreatorPool>(source);

CreatorPayout creatorPayoutToEntity(CreatorPayoutModel source) =>
    _mapper.convert<CreatorPayoutModel, CreatorPayout>(source);

KickstarterCampaign campaignToEntity(KickstarterCampaignModel source) =>
    _mapper.convert<KickstarterCampaignModel, KickstarterCampaign>(source);

KickstarterCampaignModel campaignToModel(KickstarterCampaign source) =>
    _mapper.convert<KickstarterCampaign, KickstarterCampaignModel>(source);

KickstarterLanding landingToEntity(KickstarterLandingModel source) =>
    _mapper.convert<KickstarterLandingModel, KickstarterLanding>(source);

KickstarterPoll pollToEntity(KickstarterPollModel source) =>
    _mapper.convert<KickstarterPollModel, KickstarterPoll>(source);

KickstarterContent contentToEntity(KickstarterContentModel source) =>
    _mapper.convert<KickstarterContentModel, KickstarterContent>(source);

KickstarterContentModel contentToModel(KickstarterContent source) =>
    _mapper.convert<KickstarterContent, KickstarterContentModel>(source);

MyBacker myBackerToEntity(MyBackerModel source) =>
    _mapper.convert<MyBackerModel, MyBacker>(source);

BackerWall backerWallToEntity(BackerWallModel source) =>
    _mapper.convert<BackerWallModel, BackerWall>(source);

AdminBacker adminBackerToEntity(AdminBackerModel source) =>
    _mapper.convert<AdminBackerModel, AdminBacker>(source);

BackerBadgeTierEntry badgeTierToEntity(BadgeTierModel source) =>
    _mapper.convert<BadgeTierModel, BackerBadgeTierEntry>(source);

BadgeTierModel badgeTierToModel(BackerBadgeTierEntry source) =>
    _mapper.convert<BackerBadgeTierEntry, BadgeTierModel>(source);
