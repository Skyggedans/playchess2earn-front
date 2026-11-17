import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_sponsor.freezed.dart';

/// The brand a player acts for, as their public profile names it (EG-756) —
/// what a visitor's sponsor card on the profile draws.
///
/// Only ever a brand whose page is public: the server names a verified or a
/// restricted brand and nothing else, so [isVerified] false means restricted
/// (approved once, spending suspended), never a draft. Null on a [User] means
/// the player acts for no such brand — or the server predates the field.
@Freezed(fromJson: false, toJson: false)
abstract class UserSponsor with _$UserSponsor {
  const factory UserSponsor({
    required int id,

    /// The `/sponsor/{slug}` path segment the card's "Page" link opens.
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    required bool isVerified,
  }) = _UserSponsor;
}
