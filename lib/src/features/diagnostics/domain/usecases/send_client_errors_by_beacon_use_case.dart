import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/repositories/client_error_repository.dart';

/// Sends a batch the way a page that is being discarded can: through the
/// browser, which delivers it after the page is gone.
///
/// Synchronous, because the caller is inside the browser event and an awaited
/// send would be cut off with the page. False means nothing was queued.
class SendClientErrorsByBeaconUseCase {
  const SendClientErrorsByBeaconUseCase({required this._clientErrorRepository});

  final ClientErrorRepository _clientErrorRepository;

  bool call(ClientErrorBatch batch) =>
      _clientErrorRepository.sendByBeacon(batch);
}
