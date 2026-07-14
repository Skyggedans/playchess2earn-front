import 'package:freezed_annotation/freezed_annotation.dart';

part 'reputation.freezed.dart';

/// Who decided a reputation change: an automatic detector, a Tribunal verdict,
/// or a platform (system) action.
enum ReputationSource { auto, tribunal, system }

/// A user's current reputation standing: the 0–100 [score] and its derived
/// 12-month [trend]. The consequence band (colour/perks) is derived from the
/// score at the presentation layer (`repBandFor`).
@Freezed(fromJson: false, toJson: false)
abstract class Reputation with _$Reputation {
  const factory Reputation({
    required int score,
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
