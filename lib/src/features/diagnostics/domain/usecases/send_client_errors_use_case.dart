import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/repositories/client_error_repository.dart';

class SendClientErrorsUseCase {
  const SendClientErrorsUseCase({required this._clientErrorRepository});

  final ClientErrorRepository _clientErrorRepository;

  Future<void> call(ClientErrorBatch batch) =>
      _clientErrorRepository.send(batch);
}
