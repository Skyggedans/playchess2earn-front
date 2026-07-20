import 'package:playchess2earn/src/features/user/data/api/referral_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/referral_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/referral.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/referral_repository.dart';

class ReferralRepositoryImpl implements ReferralRepository {
  ReferralRepositoryImpl({required this._api});

  final ReferralApi _api;

  @override
  Future<ReferralSummary> getSummary() async {
    final model = await _api.getSummary();

    return referralSummaryModelToEntity(model);
  }

  @override
  Future<List<ReferralInvite>> getInvites() async {
    final models = await _api.getInvites();

    return models.map(referralInviteModelToEntity).toList();
  }

  @override
  Future<List<ReferralHistoryEntry>> getHistory() async {
    final models = await _api.getHistory();

    return models.map(referralHistoryEntryModelToEntity).toList();
  }

  @override
  Future<ReferralSummary> setPrivacy(ReferralLeaderboardPrivacy privacy) async {
    final model = await _api.setPrivacy(
      request: ReferralPrivacyModel(
        leaderboardPrivacy: encodeReferralLeaderboardPrivacy(privacy),
      ),
    );

    return referralSummaryModelToEntity(model);
  }

  @override
  Future<ReferralLeaderboard> getLeaderboard() async {
    final model = await _api.getLeaderboard();

    return referralLeaderboardModelToEntity(model);
  }

  @override
  Future<void> claim(String code) =>
      _api.claim(request: ReferralClaimModel(code: code));

  @override
  Future<ReferralPreview> getPreview(String code) async {
    final model = await _api.getPreview(code: code);

    return referralPreviewModelToEntity(model);
  }

  @override
  Future<void> recordVisit(String code) => _api.recordVisit(code: code);
}
