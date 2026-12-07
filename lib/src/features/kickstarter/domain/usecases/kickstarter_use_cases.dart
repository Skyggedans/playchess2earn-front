import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';

/// Sends a creator program application (EG-875).
class ApplyAsCreatorUseCase {
  const ApplyAsCreatorUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<void> call(CreatorApplication application) =>
      _repository.apply(application);
}

/// Confirms an application's email from the mailed link.
class ConfirmCreatorApplicationUseCase {
  const ConfirmCreatorApplicationUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<void> call(String token) => _repository.confirmApplication(token);
}

class GetCreatorDashboardUseCase {
  const GetCreatorDashboardUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<CreatorDashboard> call() => _repository.dashboard();
}

class AddCreatorPublicationUseCase {
  const AddCreatorPublicationUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<CreatorPublication> call({
    required String url,
    required CreatorPlatform platform,
    required DateTime publishedOn,
  }) => _repository.addPublication(
    url: url,
    platform: platform,
    publishedOn: publishedOn,
  );
}

class GetKickstarterCampaignUseCase {
  const GetKickstarterCampaignUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<KickstarterCampaign> call() => _repository.campaign();
}

/// The admin's actions on the campaign and the creator program, one door over
/// the admin repository: every method is a single call with no rule of its
/// own, so a class per method would only repeat the repository.
class ManageKickstarterUseCase {
  const ManageKickstarterUseCase({required this._repository});

  final KickstarterAdminRepository _repository;

  Future<KickstarterCampaign> campaign() => _repository.campaign();

  Future<KickstarterContent> content() => _repository.content();

  Future<({int rows, int created, int updated})> importBackers(String csv) =>
      _repository.importBackers(csv);

  Future<List<AdminBacker>> backers() => _repository.backers();

  Future<List<BackerBadgeTierEntry>> badgeTiers() => _repository.badgeTiers();

  Future<List<BackerBadgeTierEntry>> saveBadgeTiers(
    List<BackerBadgeTierEntry> tiers,
  ) => _repository.saveBadgeTiers(tiers);

  Future<KickstarterContent> saveContent(KickstarterContent content) =>
      _repository.saveContent(content);

  Future<KickstarterCampaign> saveCampaign(KickstarterCampaign campaign) =>
      _repository.updateCampaign(campaign);

  Future<List<AdminCreator>> creators({CreatorStatus? status, String? query}) =>
      _repository.creators(status: status, query: query);

  Future<AdminCreator> approve(int id) => _repository.approve(id);

  Future<AdminCreator> reject(int id) => _repository.reject(id);

  Future<CreatorPublication> verifyPublication(
    int id, {
    required bool verified,
  }) => _repository.verifyPublication(id, verified: verified);

  Future<String> tagsCsv() => _repository.tagsCsv();

  Future<String> subscriptionsCsv() => _repository.subscriptionsCsv();

  Future<List<KickstarterTagResult>> results() => _repository.results();

  Future<KickstarterTagResult> saveResult(KickstarterTagResult result) =>
      _repository.upsertResult(result);

  Future<List<KickstarterTagResult>> importResults(String csv) =>
      _repository.importResults(csv);

  Future<List<CreatorFunnelRow>> funnel() => _repository.funnel();

  Future<CreatorPool> pool() => _repository.pool();

  Future<List<CreatorPayout>> payouts() => _repository.payouts();

  Future<List<CreatorPayout>> generatePayouts() =>
      _repository.generatePayouts();

  Future<CreatorPayout> updatePayout(
    int id, {
    required CreatorPayoutStatus status,
    DateTime? paidOn,
    String? method,
    String? comment,
  }) => _repository.updatePayout(
    id,
    status: status,
    paidOn: paidOn,
    method: method,
    comment: comment,
  );

  Future<String> payoutsCsv() => _repository.payoutsCsv();
}

/// The landing in one read (EG-876).
class GetKickstarterLandingUseCase {
  const GetKickstarterLandingUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<KickstarterLanding> call() => _repository.landing();
}

/// "Notify me at launch", with the first-touch tag the visitor arrived with.
class NotifyAtLaunchUseCase {
  const NotifyAtLaunchUseCase({
    required this._repository,
    required this._currentRefTag,
  });

  final KickstarterRepository _repository;

  /// The visitor's first-touch tag now, or null.
  final Future<String?> Function() _currentRefTag;

  Future<void> call({required String email, String? honeypot}) async =>
      _repository.subscribe(
        email: email,
        refTag: await _currentRefTag(),
        honeypot: honeypot,
      );
}

class ConfirmLaunchSubscriptionUseCase {
  const ConfirmLaunchSubscriptionUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<void> call(String token) => _repository.confirmSubscription(token);
}

/// One vote per account or email; the server keeps the first.
class VoteInKickstarterPollUseCase {
  const VoteInKickstarterPollUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<KickstarterPoll> call(int optionIndex, {String? email}) =>
      _repository.vote(optionIndex, email: email);
}

class GetShareLinkUseCase {
  const GetShareLinkUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<String> call() => _repository.shareLink();
}

/// A backer's own side (EG-877): their status, linking by a mailed code, and
/// the wall choice; plus the public wall.
class BackerUseCase {
  const BackerUseCase({required this._repository});

  final KickstarterRepository _repository;

  Future<MyBacker> mine() => _repository.myBacker();

  /// Mails a code to [email] if it is an active backer; says nothing either way.
  Future<void> requestLink(String email) =>
      _repository.requestBackerLink(email.trim());

  Future<void> confirmLink(String code) =>
      _repository.confirmBackerLink(code.trim());

  Future<void> updateWall({required bool showPublicly, String? publicName}) =>
      _repository.updateBackerWall(
        showPublicly: showPublicly,
        publicName: publicName,
      );

  Future<BackerWall> wall({int page = 0, String? query}) =>
      _repository.backers(page: page, query: query);
}
