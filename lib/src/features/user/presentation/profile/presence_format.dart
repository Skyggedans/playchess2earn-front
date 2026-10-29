import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_presence.dart';

/// The meta-line segment for an account's presence, or an empty string.
///
/// Empty is drawn as nothing at all by `_MetaLine`, and covers the two cases
/// that are genuinely not statements about the player: a null [presence], which
/// means their privacy setting does not admit this viewer, and an offline
/// account with no stamp, which means we have never seen them since the column
/// existed. Neither is "away", and saying so would be inventing a fact.
///
/// The buckets get coarser as they get older on purpose. "Last seen 3 min ago"
/// is useful; "last seen 4 days, 2 hours ago" is a surveillance readout, and
/// the honest resolution at that distance is a date.
String presenceLabel(
  BuildContext context,
  UserPresence? presence, {
  DateTime? now,
}) {
  final t = context.t.user.profile.status;

  if (presence == null) return '';

  if (presence.isOnline) return t.onlineNow;

  final at = presence.lastSeenAt;

  if (at == null) return '';

  final elapsed = (now ?? DateTime.now()).difference(at);

  // A clock that disagrees with the server's, or a stamp written between the
  // response and this frame, reads as "just now" rather than as the future.
  if (elapsed.inMinutes < 1) return t.lastSeenJustNow;

  if (elapsed.inMinutes < 60) {
    return t.lastSeenMinutes(minutes: elapsed.inMinutes);
  }

  if (elapsed.inHours < 24) return t.lastSeenHours(hours: elapsed.inHours);

  if (elapsed.inDays < 7) return t.lastSeenDays(days: elapsed.inDays);

  return t.lastSeenOn(date: DateFormat.yMMMd(appDateLocale).format(at));
}
