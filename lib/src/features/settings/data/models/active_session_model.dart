import 'package:freezed_annotation/freezed_annotation.dart';

part 'active_session_model.freezed.dart';
part 'active_session_model.g.dart';

/// Wire model for one active login session — mirrors the backend `SessionDto`.
/// [lastActiveAt] is epoch millis; [isCurrent] flags the caller's own device.
@Freezed(copyWith: false, equal: false)
abstract class ActiveSessionModel with _$ActiveSessionModel {
  const factory ActiveSessionModel({
    required String id,
    String? deviceName,
    String? userAgent,
    required int lastActiveAt,
    required bool isCurrent,
  }) = _ActiveSessionModel;

  factory ActiveSessionModel.fromJson(Map<String, dynamic> json) =>
      _$ActiveSessionModelFromJson(json);
}
