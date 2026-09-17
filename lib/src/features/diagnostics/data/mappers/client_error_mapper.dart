import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/features/diagnostics/data/models/client_error_models.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';

import 'client_error_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ClientErrorReport, ClientErrorReportModel>(
    fields: [
      Field('kind', custom: ClientErrorMapper.kind),
      Field('occurredAt', custom: ClientErrorMapper.occurredAt),
    ],
  ),
  MapType<ClientErrorBatch, ClientErrorBatchRequest>(),
])
class ClientErrorMapper extends $ClientErrorMapper {
  const ClientErrorMapper();

  /// Spelled out rather than upper-casing the name, so a kind added to the
  /// enum cannot reach the wire without a decision about what the server
  /// calls it.
  static ClientErrorModelKind kind(ClientErrorReport report) =>
      switch (report.kind) {
        .uncaught => .UNCAUGHT,
        .flutter => .FLUTTER,
        .provider => .PROVIDER,
        .network => .NETWORK,
        .realtime => .REALTIME,
        .log => .LOG,
      };

  /// Epoch millis, like every other timestamp the backend takes: it has no
  /// JSR-310 module, so an ISO string would be a 500 once the field is
  /// non-null.
  static int occurredAt(ClientErrorReport report) =>
      report.occurredAt.millisecondsSinceEpoch;
}
