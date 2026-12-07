import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// A request the server refused, with its message for the screen.
class KickstarterException implements Exception {
  const KickstarterException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'KickstarterException($statusCode, $message)';
}

abstract interface class KickstarterRepository {
  Future<KickstarterCampaign> campaign();

  Future<KickstarterLanding> landing();

  Future<void> subscribe({
    required String email,
    String? refTag,
    String? honeypot,
  });

  Future<void> confirmSubscription(String token);

  Future<KickstarterPoll> vote(int optionIndex, {String? email});

  /// The signed-in account's own `/r/{tag}` link.
  Future<String> shareLink();

  Future<BackerWall> backers({int page = 0, String? query});

  Future<MyBacker> myBacker();

  Future<void> requestBackerLink(String email);

  Future<void> confirmBackerLink(String code);

  Future<void> updateBackerWall({
    required bool showPublicly,
    String? publicName,
  });

  Future<void> apply(CreatorApplication application);

  Future<void> confirmApplication(String token);

  Future<CreatorDashboard> dashboard();

  Future<CreatorPublication> addPublication({
    required String url,
    required CreatorPlatform platform,
    required DateTime publishedOn,
  });
}

abstract interface class KickstarterAdminRepository {
  Future<KickstarterCampaign> campaign();

  Future<KickstarterContent> content();

  /// Imports Kickstarter's backer report; returns how many rows were read,
  /// created and updated.
  Future<({int rows, int created, int updated})> importBackers(String csv);

  Future<List<AdminBacker>> backers();

  Future<List<BackerBadgeTierEntry>> badgeTiers();

  Future<List<BackerBadgeTierEntry>> saveBadgeTiers(
    List<BackerBadgeTierEntry> tiers,
  );

  Future<KickstarterContent> saveContent(KickstarterContent content);

  Future<KickstarterCampaign> updateCampaign(KickstarterCampaign campaign);

  Future<List<AdminCreator>> creators({CreatorStatus? status, String? query});

  Future<AdminCreator> approve(int id);

  Future<AdminCreator> reject(int id);

  Future<CreatorPublication> verifyPublication(
    int id, {
    required bool verified,
  });

  Future<String> tagsCsv();

  Future<String> subscriptionsCsv();

  Future<List<KickstarterTagResult>> results();

  Future<KickstarterTagResult> upsertResult(KickstarterTagResult result);

  Future<List<KickstarterTagResult>> importResults(String csv);

  Future<List<CreatorFunnelRow>> funnel();

  Future<CreatorPool> pool();

  Future<List<CreatorPayout>> payouts();

  Future<List<CreatorPayout>> generatePayouts();

  Future<CreatorPayout> updatePayout(
    int id, {
    required CreatorPayoutStatus status,
    DateTime? paidOn,
    String? method,
    String? comment,
  });

  Future<String> payoutsCsv();
}
