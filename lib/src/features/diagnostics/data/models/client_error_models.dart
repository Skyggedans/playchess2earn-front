// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';

part 'client_error_models.freezed.dart';
part 'client_error_models.g.dart';

Map<String, dynamic> serializeClientErrorBatchRequest(
  ClientErrorBatchRequest value,
) => value.toJson();

/// The server's `kind` whitelist; anything else it files as `OTHER`.
enum ClientErrorModelKind {
  UNCAUGHT,
  FLUTTER,
  PROVIDER,
  NETWORK,
  REALTIME,
  LOG,
}

/// Wire model for one report — mirrors `ClientErrorReportDto`. Every
/// timestamp is epoch ms; the server refuses (400) rather than truncates a
/// field over its limit, which the entity already enforces.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ClientErrorReportModel with _$ClientErrorReportModel {
  const factory ClientErrorReportModel({
    required ClientErrorModelKind kind,
    required String message,
    String? errorType,
    String? stackTrace,
    String? source,
    String? httpMethod,
    int? httpStatus,
    String? route,
    required String fingerprint,
    required int occurredAt,
  }) = _ClientErrorReportModel;
}

/// Request body for `POST /client-errors` — mirrors `ClientErrorBatchDto`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ClientErrorBatchRequest with _$ClientErrorBatchRequest {
  const factory ClientErrorBatchRequest({
    required List<ClientErrorReportModel> reports,
    required String buildId,
    required String platform,
  }) = _ClientErrorBatchRequest;
}
