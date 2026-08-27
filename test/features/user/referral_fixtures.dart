import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';

/// Referral fixtures for the widget tests, ported from
/// `design/referrals-data.jsx`.
///
/// They lived in `lib/` to feed a signed-out preview of `/@me` — a route that
/// is auth-gated, so the preview was only ever reachable in the frame before
/// the session resolved. The tab reads its providers now; these exist to
/// override them.

const ReferralSummary referralSummaryFixture = ReferralSummary(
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
  leaderboardPrivacy: .opted,
);

/// Demo invites — the mockup's `REF_INVITES`, minus its `invited`-status row:
/// a link visit is anonymous, so an invite that never became an account has no
/// nickname to list. That stage lives in the funnel's top bar instead.
final List<ReferralInvite> referralInvitesFixture = [
  ReferralInvite(
    nickname: 'pawn_stars99',
    joinedAt: DateTime(2026, 6, 8),
    status: .active,
    reward: 5,
  ),
  ReferralInvite(
    nickname: 'silentrook88',
    joinedAt: DateTime(2026, 6, 6),
    status: .active,
    reward: 5,
  ),
  ReferralInvite(
    nickname: 'mira_takes',
    joinedAt: DateTime(2026, 6, 5),
    status: .active,
    reward: 5,
  ),
  ReferralInvite(
    nickname: 'deepfork',
    joinedAt: DateTime(2026, 6, 3),
    status: .joined,
  ),
  ReferralInvite(
    nickname: 'queensgambit_o',
    joinedAt: DateTime(2026, 6),
    status: .active,
    reward: 5,
  ),
  ReferralInvite(
    nickname: 'tal_fan_77',
    joinedAt: DateTime(2026, 5, 30),
    status: .joined,
  ),
  ReferralInvite(
    nickname: 'knightmare_e4',
    joinedAt: DateTime(2026, 5, 28),
    status: .active,
    reward: 5,
  ),
];

/// Demo accrual log — the mockup's `REF_HISTORY`, minus its "Moved to wallet"
/// row: with no wallet, credit only ever moves one way.
final List<ReferralHistoryEntry> referralHistoryFixture = [
  ReferralHistoryEntry(
    nickname: 'pawn_stars99',
    amount: 5,
    state: .paid,
    at: DateTime(2026, 6, 8),
  ),
  ReferralHistoryEntry(
    nickname: 'silentrook88',
    amount: 5,
    state: .paid,
    at: DateTime(2026, 6, 6),
  ),
  ReferralHistoryEntry(
    nickname: 'mira_takes',
    amount: 5,
    state: .clearing,
    at: DateTime(2026, 6, 5),
  ),
  ReferralHistoryEntry(
    nickname: 'queensgambit_o',
    amount: 5,
    state: .paid,
    at: DateTime(2026, 6),
  ),
  ReferralHistoryEntry(
    nickname: 'knightmare_e4',
    amount: 5,
    state: .paid,
    at: DateTime(2026, 5, 28),
  ),
];

/// Demo leaderboard — the mockup's `REF_LEADERS`. Regions are country codes:
/// `User` carries a country and no city, so `Lagos, NG` is not reproducible.
const ReferralLeaderboard referralLeaderboardFixture = ReferralLeaderboard(
  privacy: .opted,
  entries: [
    ReferralLeaderboardEntry(
      rank: 1,
      nickname: 'opening_theory',
      region: 'NG',
      activeCount: 38,
      earned: 190,
      isMe: false,
    ),
    ReferralLeaderboardEntry(
      rank: 2,
      nickname: 'zugzwang_zoe',
      region: 'PH',
      activeCount: 29,
      earned: 145,
      isMe: false,
    ),
    ReferralLeaderboardEntry(
      rank: 3,
      nickname: 'rook_lift',
      region: 'KE',
      activeCount: 24,
      earned: 120,
      isMe: false,
    ),
    ReferralLeaderboardEntry(
      rank: 4,
      nickname: 'en_passant_ed',
      region: 'PK',
      activeCount: 19,
      earned: 95,
      isMe: false,
    ),
    ReferralLeaderboardEntry(
      rank: 5,
      nickname: 'fianchetto_fi',
      region: 'CO',
      activeCount: 16,
      earned: 80,
      isMe: false,
    ),
  ],
  me: ReferralLeaderboardEntry(
    rank: 14,
    nickname: 'winged004',
    region: 'GE',
    activeCount: 7,
    earned: 35,
    isMe: true,
  ),
);
