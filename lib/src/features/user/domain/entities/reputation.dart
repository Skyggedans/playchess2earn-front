import 'package:freezed_annotation/freezed_annotation.dart';

part 'reputation.freezed.dart';

/// Who decided a reputation change: an automatic detector, a Tribunal verdict,
/// or a platform (system) action.
enum ReputationSource { auto, tribunal, system }

/// The consequence band a reputation score falls into — mirrors the backend
/// `ReputationBand`, which derives it and sends it on the wire. Each band is
/// inclusive of its floor ([min]).
///
/// A band is a label on the SCORE, and nothing more: it is not an account lock.
/// A lock is a separate, explicit sanction (see [AccountLock]) — reputation
/// starts at 80 and the harshest single penalty is −40, so no verdict can reach
/// the [suspended] floor of 30.
enum ReputationBand {
  excellent(90),
  good(70),
  warning(50),
  restricted(30),
  suspended(0);

  const ReputationBand(this.min);

  /// The band's inclusive score floor. Mirrors the backend enum's `min` and
  /// drives the bands-ladder ranges.
  final int min;

  /// The band for [score]. Mirrors the backend `ReputationBand.of`, and is used
  /// ONLY where the client holds a bare score and nothing that carries a band —
  /// today that is `ReputationPill`, whose score arrives on a realtime frame
  /// that has no room for one. Wherever a band exists on the wire, read it:
  /// [Reputation.band] on the profile tab, `User.reputationBand` on the header
  /// chip. Two ladders is how the two disagree.
  static ReputationBand of(int score) =>
      values.firstWhere((band) => score >= band.min);

  /// True when this band is [other] or worse.
  ///
  /// Bands are declared best-first, so this is an index comparison — spelled out
  /// here rather than at each call site, because `index >=` reads as the
  /// opposite of what it means. Mirrors the backend's `ReputationBand.isAtOrBelow`.
  bool isAtOrBelow(ReputationBand other) => index >= other.index;
}

/// A user's current reputation standing: the 0–100 [score], the [band] the
/// backend derived from it, and the 12-month [trend].
@Freezed(fromJson: false, toJson: false)
abstract class Reputation with _$Reputation {
  const factory Reputation({
    required int score,
    required ReputationBand band,
    required List<ReputationTrendPoint> trend,
  }) = _Reputation;
}

/// One monthly point on the reputation trend line.
@Freezed(fromJson: false, toJson: false)
abstract class ReputationTrendPoint with _$ReputationTrendPoint {
  const factory ReputationTrendPoint({
    required DateTime at,
    required int score,
  }) = _ReputationTrendPoint;
}

/// One entry in a user's reputation history: the signed [delta] applied, the
/// human [reason], who decided it ([source]) and an optional Tribunal [caseId].
@Freezed(fromJson: false, toJson: false)
abstract class ReputationEvent with _$ReputationEvent {
  const factory ReputationEvent({
    required int id,
    required int delta,
    required String reason,
    required ReputationSource source,
    int? caseId,
    String? gameId,
    required DateTime createdAt,
  }) = _ReputationEvent;
}
