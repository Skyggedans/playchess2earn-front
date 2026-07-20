import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';

abstract interface class ReferralRepository {
  Future<ReferralSummary> getSummary();

  Future<List<ReferralInvite>> getInvites();

  Future<List<ReferralHistoryEntry>> getHistory();

  Future<ReferralSummary> setPrivacy(ReferralLeaderboardPrivacy privacy);

  Future<ReferralLeaderboard> getLeaderboard();

  Future<void> claim(String code);

  Future<ReferralPreview> getPreview(String code);

  Future<void> recordVisit(String code);
}
