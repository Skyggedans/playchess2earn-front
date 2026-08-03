import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/referral_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/referral.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';

void main() {
  group('enum decoding', () {
    test('maps every status arm', () {
      expect(decodeReferralStatus(.JOINED), ReferralStatus.joined);
      expect(decodeReferralStatus(.ACTIVE), ReferralStatus.active);
    });

    test('maps every accrual state arm', () {
      expect(decodeReferralAccrualState(.PAID), ReferralAccrualState.paid);
      expect(
        decodeReferralAccrualState(.CLEARING),
        ReferralAccrualState.clearing,
      );
    });

    test('maps every privacy arm, both directions', () {
      for (final (wire, entity) in [
        (
          ReferralModelLeaderboardPrivacy.OPTED,
          ReferralLeaderboardPrivacy.opted,
        ),
        (ReferralModelLeaderboardPrivacy.ANON, ReferralLeaderboardPrivacy.anon),
        (
          ReferralModelLeaderboardPrivacy.HIDDEN,
          ReferralLeaderboardPrivacy.hidden,
        ),
      ]) {
        expect(decodeReferralLeaderboardPrivacy(wire), entity);
        expect(encodeReferralLeaderboardPrivacy(entity), wire);
      }
    });
  });

  group('referralSummaryModelToEntity', () {
    test('carries the whole summary across', () {
      final entity = referralSummaryModelToEntity(
        const ReferralSummaryModel(
          code: 'WINGED004',
          link: 'https://playchess2earn.com/join/WINGED004',
          referrerReward: 5,
          friendBonus: 3,
          invitedCount: 24,
          joinedCount: 11,
          activeCount: 7,
          available: 25,
          clearing: 10,
          earnedTotal: 35,
          leaderboardPrivacy: .ANON,
        ),
      );

      expect(entity.code, 'WINGED004');
      expect(entity.link, 'https://playchess2earn.com/join/WINGED004');
      expect(entity.invitedCount, 24);
      expect(entity.activeCount, 7);
      expect(entity.available, 25);
      expect(entity.leaderboardPrivacy, ReferralLeaderboardPrivacy.anon);
    });
  });

  group('referralInviteModelToEntity', () {
    test('turns epoch millis into a DateTime', () {
      final at = DateTime.utc(2026, 6, 8);

      final entity = referralInviteModelToEntity(
        ReferralInviteModel(
          nickname: 'pawn_stars99',
          joinedAt: at.millisecondsSinceEpoch,
          status: .ACTIVE,
          reward: 5,
        ),
      );

      expect(entity.joinedAt.toUtc(), at);
      expect(entity.status, ReferralStatus.active);
      expect(entity.reward, 5);
    });

    test('keeps a null reward null — joined is not yet earned', () {
      final entity = referralInviteModelToEntity(
        ReferralInviteModel(
          nickname: 'deepfork',
          joinedAt: DateTime.utc(2026, 6, 3).millisecondsSinceEpoch,
          status: .JOINED,
        ),
      );

      expect(entity.reward, isNull);
      expect(entity.status, ReferralStatus.joined);
    });
  });

  group('referralHistoryEntryModelToEntity', () {
    test('turns epoch millis into a DateTime and maps the state', () {
      final at = DateTime.utc(2026, 6, 5);

      final entity = referralHistoryEntryModelToEntity(
        ReferralHistoryEntryModel(
          nickname: 'mira_takes',
          amount: 5,
          state: .CLEARING,
          at: at.millisecondsSinceEpoch,
        ),
      );

      expect(entity.at.toUtc(), at);
      expect(entity.state, ReferralAccrualState.clearing);
    });
  });

  group('referralLeaderboardModelToEntity', () {
    test('maps entries, privacy and the appended own row', () {
      final entity = referralLeaderboardModelToEntity(
        const ReferralLeaderboardModel(
          privacy: .ANON,
          entries: [
            ReferralLeaderboardEntryModel(
              rank: 1,
              nickname: 'opening_theory',
              region: 'NG',
              activeCount: 38,
              earned: 190,
              isMe: false,
            ),
          ],
          me: ReferralLeaderboardEntryModel(
            rank: 14,
            nickname: 'winged004',
            region: 'GE',
            activeCount: 7,
            earned: 35,
            isMe: true,
          ),
        ),
      );

      expect(entity.privacy, ReferralLeaderboardPrivacy.anon);
      expect(entity.entries.single.nickname, 'opening_theory');
      expect(entity.me?.rank, 14);
      expect(entity.me?.isMe, isTrue);
    });

    test('keeps an anonymised row nameless', () {
      final entity = referralLeaderboardModelToEntity(
        const ReferralLeaderboardModel(
          privacy: .ANON,
          entries: [
            ReferralLeaderboardEntryModel(
              rank: 1,
              region: 'PH',
              activeCount: 29,
              earned: 145,
              isMe: false,
            ),
          ],
        ),
      );

      expect(entity.entries.single.nickname, isNull);
      expect(entity.me, isNull);
    });
  });

  group('referralPreviewModelToEntity', () {
    test('names the referrer', () {
      final entity = referralPreviewModelToEntity(
        const ReferralPreviewModel(
          code: 'WINGED004',
          referrerNickname: 'winged004',
          friendBonus: 3,
        ),
      );

      expect(entity.referrerNickname, 'winged004');
      expect(entity.friendBonus, 3);
    });
  });

  group('fromJson', () {
    test('reads a summary off the wire', () {
      final model = ReferralSummaryModel.fromJson(const {
        'code': 'WINGED004',
        'link': 'https://playchess2earn.com/join/WINGED004',
        'referrerReward': 5.0,
        'friendBonus': 3.0,
        'invitedCount': 24,
        'joinedCount': 11,
        'activeCount': 7,
        'available': 25.0,
        'clearing': 10.0,
        'earnedTotal': 35.0,
        'leaderboardPrivacy': 'HIDDEN',
      });

      expect(model.code, 'WINGED004');
      expect(model.leaderboardPrivacy, ReferralModelLeaderboardPrivacy.HIDDEN);
    });
  });
}
