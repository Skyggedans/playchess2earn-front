import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/kickstarter/data/api/kickstarter_api.dart';
import 'package:playchess2earn/src/features/kickstarter/data/mappers/kickstarter_converters.dart';
import 'package:playchess2earn/src/features/kickstarter/data/mappers/kickstarter_mapper.dart';
import 'package:playchess2earn/src/features/kickstarter/data/models/kickstarter_models.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';

/// Turns a refused call into a [KickstarterException] with the server's own
/// sentence, which is written for people (`ApiException` on the back).
Future<T> _guard<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    final data = e.response?.data;
    final message = data is Map && data['message'] is String
        ? data['message'] as String
        : 'Something went wrong. Please try again.';

    throw KickstarterException(message, statusCode: e.response?.statusCode);
  }
}

class KickstarterRepositoryImpl implements KickstarterRepository {
  KickstarterRepositoryImpl({required this._api});

  final KickstarterApi _api;

  @override
  Future<KickstarterCampaign> campaign() =>
      _guard(() async => campaignToEntity(await _api.campaign()));

  @override
  Future<KickstarterLanding> landing() =>
      _guard(() async => landingToEntity(await _api.landing()));

  @override
  Future<void> subscribe({
    required String email,
    String? refTag,
    String? honeypot,
  }) => _guard(
    () => _api.subscribe(
      SubscribeModel(email: email, refTag: refTag, website: honeypot),
    ),
  );

  @override
  Future<void> confirmSubscription(String token) =>
      _guard(() => _api.confirmSubscription(ConfirmTokenModel(token: token)));

  @override
  Future<KickstarterPoll> vote(int optionIndex, {String? email}) => _guard(
    () async => pollToEntity(
      await _api.vote(VoteModel(optionIndex: optionIndex, email: email)),
    ),
  );

  @override
  Future<String> shareLink() =>
      _guard(() async => (await _api.shareLink()).url);

  @override
  Future<BackerWall> backers({int page = 0, String? query}) => _guard(
    () async =>
        backerWallToEntity(await _api.backers(page: page, query: query)),
  );

  @override
  Future<MyBacker> myBacker() =>
      _guard(() async => myBackerToEntity(await _api.myBacker()));

  @override
  Future<void> requestBackerLink(String email) =>
      _guard(() => _api.requestBackerLink(EmailModel(email: email)));

  @override
  Future<void> confirmBackerLink(String code) =>
      _guard(() => _api.confirmBackerLink(CodeModel(code: code)));

  @override
  Future<void> updateBackerWall({
    required bool showPublicly,
    String? publicName,
  }) => _guard(
    () => _api.updateBackerWall(
      WallSettingsModel(showPublicly: showPublicly, publicName: publicName),
    ),
  );

  @override
  Future<void> apply(CreatorApplication application) =>
      _guard(() => _api.apply(creatorApplicationToModel(application)));

  @override
  Future<void> confirmApplication(String token) =>
      _guard(() => _api.confirmApplication(ConfirmTokenModel(token: token)));

  @override
  Future<CreatorDashboard> dashboard() =>
      _guard(() async => creatorDashboardToEntity(await _api.dashboard()));

  @override
  Future<CreatorPublication> addPublication({
    required String url,
    required CreatorPlatform platform,
    required DateTime publishedOn,
  }) => _guard(() async {
    final model = await _api.addPublication(
      NewPublicationModel(
        url: url,
        platform: platformToWire(platform),
        publishedOn: dateToWire(publishedOn),
      ),
    );

    return creatorPublicationToEntity(model);
  });
}

class KickstarterAdminRepositoryImpl implements KickstarterAdminRepository {
  KickstarterAdminRepositoryImpl({required this._api});

  final KickstarterAdminApi _api;

  @override
  Future<KickstarterCampaign> campaign() =>
      _guard(() async => campaignToEntity(await _api.campaign()));

  @override
  Future<({int rows, int created, int updated})> importBackers(String csv) =>
      _guard(() async {
        final result = await _api.importBackers(csv);

        return (
          rows: result.rows,
          created: result.created,
          updated: result.updated,
        );
      });

  @override
  Future<List<AdminBacker>> backers() => _guard(
    () async => (await _api.backers()).map(adminBackerToEntity).toList(),
  );

  @override
  Future<List<BackerBadgeTierEntry>> badgeTiers() => _guard(
    () async => (await _api.badgeTiers()).tiers.map(badgeTierToEntity).toList(),
  );

  @override
  Future<List<BackerBadgeTierEntry>> saveBadgeTiers(
    List<BackerBadgeTierEntry> tiers,
  ) => _guard(() async {
    final saved = await _api.saveBadgeTiers(
      BadgeTiersModel(tiers: tiers.map(badgeTierToModel).toList()),
    );

    return saved.tiers.map(badgeTierToEntity).toList();
  });

  @override
  Future<KickstarterContent> content() =>
      _guard(() async => contentToEntity(await _api.content()));

  @override
  Future<KickstarterContent> saveContent(KickstarterContent content) => _guard(
    () async =>
        contentToEntity(await _api.saveContent(contentToModel(content))),
  );

  @override
  Future<KickstarterCampaign> updateCampaign(KickstarterCampaign campaign) =>
      _guard(
        () async => campaignToEntity(
          await _api.updateCampaign(campaignToModel(campaign)),
        ),
      );

  @override
  Future<List<AdminCreator>> creators({CreatorStatus? status, String? query}) =>
      _guard(() async {
        final models = await _api.creators(
          status: status?.name.toUpperCase(),
          query: query,
        );

        return models.map(adminCreatorToEntity).toList();
      });

  @override
  Future<AdminCreator> approve(int id) =>
      _guard(() async => adminCreatorToEntity(await _api.approve(id)));

  @override
  Future<AdminCreator> reject(int id) =>
      _guard(() async => adminCreatorToEntity(await _api.reject(id)));

  @override
  Future<CreatorPublication> verifyPublication(
    int id, {
    required bool verified,
  }) => _guard(
    () async =>
        creatorPublicationToEntity(await _api.verifyPublication(id, verified)),
  );

  @override
  Future<String> tagsCsv() => _guard(_api.tagsCsv);

  @override
  Future<String> subscriptionsCsv() => _guard(_api.subscriptionsCsv);

  @override
  Future<List<KickstarterTagResult>> results() => _guard(
    () async => (await _api.results()).map(tagResultToEntity).toList(),
  );

  @override
  Future<KickstarterTagResult> upsertResult(KickstarterTagResult result) =>
      _guard(
        () async => tagResultToEntity(
          await _api.upsertResult(tagResultToModel(result)),
        ),
      );

  @override
  Future<List<KickstarterTagResult>> importResults(String csv) => _guard(
    () async => (await _api.importResults(csv)).map(tagResultToEntity).toList(),
  );

  @override
  Future<List<CreatorFunnelRow>> funnel() => _guard(
    () async => (await _api.funnel()).map(creatorFunnelRowToEntity).toList(),
  );

  @override
  Future<CreatorPool> pool() =>
      _guard(() async => creatorPoolToEntity(await _api.pool()));

  @override
  Future<List<CreatorPayout>> payouts() => _guard(
    () async => (await _api.payouts()).map(creatorPayoutToEntity).toList(),
  );

  @override
  Future<List<CreatorPayout>> generatePayouts() => _guard(
    () async =>
        (await _api.generatePayouts()).map(creatorPayoutToEntity).toList(),
  );

  @override
  Future<CreatorPayout> updatePayout(
    int id, {
    required CreatorPayoutStatus status,
    DateTime? paidOn,
    String? method,
    String? comment,
  }) => _guard(() async {
    final model = await _api.updatePayout(
      id,
      PayoutUpdateModel(
        status: payoutStatusToWire(status),
        paidOn: paidOn == null ? null : dateToWire(paidOn),
        method: method,
        comment: comment,
      ),
    );

    return creatorPayoutToEntity(model);
  });

  @override
  Future<String> payoutsCsv() => _guard(_api.payoutsCsv);
}
