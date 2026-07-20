import 'package:intl/intl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/referral.dart';

/// Dates in the invite list and accrual log — short, month-and-day, matching
/// the mockup's `Jun 8`.
String formatInviteDate(DateTime at) => DateFormat('MMM d').format(at);

/// Money as the Referrals tab shows it: whole amounts lose their `.00`, because
/// a reward reads as "5", not "5.00", everywhere but the rewards card.
String formatReferralMoney(double amount) => amount == amount.roundToDouble()
    ? amount.toStringAsFixed(0)
    : amount.toStringAsFixed(2);

/// Money with cents always shown — the rewards card, where the split has to add
/// up on sight.
String formatReferralMoneyExact(double amount) => amount.toStringAsFixed(2);

/// A signed, literal-dollar figure for the accrual log. The log is a ledger, not
/// a balance, so it keeps the `$` and the sign rather than the coin glyph —
/// matching the mockup, which does the same.
String formatAccrual(double amount) =>
    '${amount < 0 ? '−' : '+'}\$${amount.abs().toStringAsFixed(2)}';

/// [part] as a whole percentage of [total]; 0 when there is no total to divide
/// by (a fresh account's funnel is all zeroes, not a division by zero).
int percentOf(int part, int total) =>
    total == 0 ? 0 : (part / total * 100).round();

/// Pass this as a translation's `amount` so [splitAroundAmount] can find where
/// the coin widget goes. U+FFFC is OBJECT REPLACEMENT CHARACTER — the codepoint
/// that means "an object belongs here", and the one Flutter itself uses to mark
/// a `WidgetSpan`. It cannot collide with translated prose.
const String amountSlot = '￼';

/// Splits a translated string around its [amountSlot], so the amount can be
/// rendered as a coin + figure widget instead of plain text. Returns the whole
/// string as the prefix when the slot is absent.
(String, String) splitAroundAmount(String template) {
  final at = template.indexOf(amountSlot);

  if (at < 0) return (template, '');

  return (
    template.substring(0, at),
    template.substring(at + amountSlot.length),
  );
}

/// Splits a URL into its `https://` scheme and the rest, so the scheme can be
/// dimmed — it is the part of a link nobody reads.
(String, String) splitScheme(String link) {
  final at = link.indexOf('://');

  if (at < 0) return ('', link);

  return (link.substring(0, at + 3), link.substring(at + 3));
}

/// Demo content for the signed-out `/@me` preview — mirrors
/// `design/referrals-data.jsx` so the tab has something to show without a
/// backend round trip.
const ReferralSummary demoReferralSummary = ReferralSummary(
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
final List<ReferralInvite> demoReferralInvites = [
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
final List<ReferralHistoryEntry> demoReferralHistory = [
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
const ReferralLeaderboard demoReferralLeaderboard = ReferralLeaderboard(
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
