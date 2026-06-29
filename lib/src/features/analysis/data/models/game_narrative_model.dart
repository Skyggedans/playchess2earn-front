// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_narrative_model.freezed.dart';
part 'game_narrative_model.g.dart';

/// Wire lifecycle value — mirrors the backend narrative status strings.
enum GameNarrativeModelStatus { PENDING, READY, FAILED }

@Freezed(copyWith: false, equal: false)
abstract class GameNarrativeModel with _$GameNarrativeModel {
  const factory GameNarrativeModel({
    required GameNarrativeModelStatus status,
    String? text,
  }) = _GameNarrativeModel;

  factory GameNarrativeModel.fromJson(Map<String, dynamic> json) =>
      _$GameNarrativeModelFromJson(json);
}
