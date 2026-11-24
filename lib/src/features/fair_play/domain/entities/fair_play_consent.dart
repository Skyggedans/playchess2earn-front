import 'package:freezed_annotation/freezed_annotation.dart';

part 'fair_play_consent.freezed.dart';

/// What a fair-play consent covers (EG-825).
enum FairPlayConsentScope {
  /// The checks on paid modes. Required to enter one.
  proctoring,

  /// Playing where everyone sees everyone. Not offered yet.
  arena,
}

/// One consent a player gave: to which version of the text, and when.
@Freezed(fromJson: false, toJson: false)
abstract class FairPlayGrant with _$FairPlayGrant {
  const factory FairPlayGrant({
    required int version,
    required DateTime grantedAt,
  }) = _FairPlayGrant;
}

/// The player's fair-play consent record.
///
/// Consent is versioned: when what the checks cover changes, the server moves
/// [currentVersion] on and a grant of an older version no longer opens a paid
/// mode — the player is asked again.
@Freezed(fromJson: false, toJson: false)
abstract class FairPlayConsent with _$FairPlayConsent {
  const factory FairPlayConsent({
    required int currentVersion,
    FairPlayGrant? proctoring,
    FairPlayGrant? arena,
  }) = _FairPlayConsent;

  const FairPlayConsent._();

  /// Whether the player agreed to the paid-mode checks as they stand now.
  bool get hasCurrentProctoring {
    final grant = proctoring;

    return grant != null && grant.version >= currentVersion;
  }
}
