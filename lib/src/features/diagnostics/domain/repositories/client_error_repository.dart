import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';

abstract interface class ClientErrorRepository {
  Future<void> send(ClientErrorBatch batch);

  /// Hands [batch] to the browser to deliver after the page has gone.
  ///
  /// Synchronous and fire-and-forget: the caller is inside a `pagehide`
  /// handler, where there is no time to await anything. False means the
  /// browser queued nothing — off the web, or past its beacon budget — and the
  /// reports are still the caller's.
  ///
  /// It carries no bearer token, so the batch is recorded anonymously; the
  /// endpoint accepts that by design.
  bool sendByBeacon(ClientErrorBatch batch);
}
