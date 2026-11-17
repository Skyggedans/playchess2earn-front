import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_winner_badge.freezed.dart';

/// One winner badge on a player's public profile (EG-763) — the amber pill
/// the sponsor mockup draws under the nickname, "NORDWING Champion '26".
///
/// A paid place on an event of a brand's campaigns. The server sends one only
/// for a brand whose page is public and that the player let put them on a
/// badge, so the client draws every badge it is given.
@Freezed(fromJson: false, toJson: false)
abstract class UserWinnerBadge with _$UserWinnerBadge {
  const factory UserWinnerBadge({
    required int sponsorId,

    /// The `/sponsor/{slug}` path segment a tap on the badge opens.
    required String sponsorSlug,
    required String sponsorName,
    String? logoUrl,
    String? accent,

    /// The place the player took — 1 is the brand's champion.
    required int place,

    /// When the event ended.
    required DateTime wonAt,
  }) = _UserWinnerBadge;
}
