// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';

part 'fair_play_consent.freezed.dart';
part 'fair_play_consent.g.dart';

/// Mirrors the backend's consent scope.
enum FairPlayConsentModelScope { PROCTORING, ARENA }

@Freezed(copyWith: false, equal: false)
abstract class FairPlayGrantModel with _$FairPlayGrantModel {
  const factory FairPlayGrantModel({
    required int version,

    /// Epoch ms.
    required int grantedAt,
  }) = _FairPlayGrantModel;

  factory FairPlayGrantModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayGrantModelFromJson(json);
}

/// Wire model for `GET /fair-play/consent/@me`, and the answer to a grant or a
/// withdrawal.
@Freezed(copyWith: false, equal: false)
abstract class FairPlayConsentModel with _$FairPlayConsentModel {
  const factory FairPlayConsentModel({
    required int currentVersion,
    FairPlayGrantModel? proctoring,
    FairPlayGrantModel? arena,
  }) = _FairPlayConsentModel;

  factory FairPlayConsentModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayConsentModelFromJson(json);
}

/// Request body for `POST /fair-play/consent`.
@Freezed(copyWith: false, equal: false)
abstract class FairPlayConsentGrantModel with _$FairPlayConsentGrantModel {
  const factory FairPlayConsentGrantModel({
    required FairPlayConsentModelScope scope,
    required int version,
  }) = _FairPlayConsentGrantModel;

  factory FairPlayConsentGrantModel.fromJson(Map<String, dynamic> json) =>
      _$FairPlayConsentGrantModelFromJson(json);
}
