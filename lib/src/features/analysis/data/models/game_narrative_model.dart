// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_narrative_model.freezed.dart';
part 'game_narrative_model.g.dart';

@Freezed(copyWith: false, equal: false)
abstract class GameNarrativeModel with _$GameNarrativeModel {
  const factory GameNarrativeModel({
    required String status,
    String? text,
  }) = _GameNarrativeModel;

  factory GameNarrativeModel.fromJson(Map<String, dynamic> json) =>
      _$GameNarrativeModelFromJson(json);
}
