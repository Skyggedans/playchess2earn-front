import 'package:freezed_annotation/freezed_annotation.dart';

part 'maintenance.freezed.dart';
part 'maintenance.g.dart';

MaintenanceStatusModel deserializeMaintenanceStatusModel(
  Map<String, dynamic> json,
) => MaintenanceStatusModel.fromJson(json);

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MaintenanceStatusModel with _$MaintenanceStatusModel {
  const factory MaintenanceStatusModel({
    required bool enabled,

    /// ISO-8601 UTC, sent as a string on purpose — see the server DTO.
    String? backAt,
    int? etaMinutes,
    String? note,
    MaintenancePausedGameModel? pausedGame,
  }) = _MaintenanceStatusModel;

  factory MaintenanceStatusModel.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceStatusModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MaintenancePausedGameModel with _$MaintenancePausedGameModel {
  const factory MaintenancePausedGameModel({
    required String gameId,
    String? opponentNickname,
    String? fen,
    int? moveNumber,
    int? whiteClockSeconds,
    int? blackClockSeconds,
    double? stakeUsd,
    String? viewerSide,
  }) = _MaintenancePausedGameModel;

  factory MaintenancePausedGameModel.fromJson(Map<String, dynamic> json) =>
      _$MaintenancePausedGameModelFromJson(json);
}
