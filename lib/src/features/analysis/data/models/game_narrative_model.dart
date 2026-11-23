// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_narrative_model.freezed.dart';
part 'game_narrative_model.g.dart';

/// Wire lifecycle value — mirrors the backend narrative status strings.
/// `LOCKED` (EG-807): the viewer may not read the recap until they sign in
/// or unlock the round.
enum GameNarrativeModelStatus { PENDING, READY, FAILED, LOCKED }

/// Why a `LOCKED` recap is locked.
enum GameNarrativeModelLockReason { SIGN_IN, UNLOCK, GAME_NOT_FINISHED }

@Freezed(copyWith: false, equal: false)
abstract class GameNarrativeModel with _$GameNarrativeModel {
  const factory GameNarrativeModel({
    @JsonKey(unknownEnumValue: GameNarrativeModelStatus.FAILED)
    required GameNarrativeModelStatus status,
    String? text,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    GameNarrativeModelLockReason? reason,
  }) = _GameNarrativeModel;

  factory GameNarrativeModel.fromJson(Map<String, dynamic> json) =>
      _$GameNarrativeModelFromJson(json);
}
