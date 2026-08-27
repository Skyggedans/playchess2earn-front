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
