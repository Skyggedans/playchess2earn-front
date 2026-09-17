import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';

part 'client_error_batch.freezed.dart';

/// What one flush sends: the reports plus the two facts that hold for all of
/// them — which build produced them and where it ran.
///
/// The server refuses more than twenty reports in one batch, so the reporter
/// splits a longer queue rather than the envelope growing.
@freezed
abstract class ClientErrorBatch with _$ClientErrorBatch {
  const factory ClientErrorBatch({
    required List<ClientErrorReport> reports,

    /// The git sha baked in at image build time; `dev` outside Docker.
    required String buildId,

    /// `web`, or the target platform's name — never the device's own name.
    required String platform,
  }) = _ClientErrorBatch;
}
