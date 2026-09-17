import 'package:playchess2earn/src/features/diagnostics/data/api/client_errors_api.dart';
import 'package:playchess2earn/src/features/diagnostics/data/mappers/client_error_mapper.dart';
import 'package:playchess2earn/src/features/diagnostics/data/models/client_error_models.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';
import 'package:playchess2earn/src/features/diagnostics/domain/repositories/client_error_repository.dart';

class ClientErrorRepositoryImpl implements ClientErrorRepository {
  const ClientErrorRepositoryImpl(
    this._clientErrorsApi,
    this._mapper, {
    required this._readAccessToken,
  });

  final ClientErrorsApi _clientErrorsApi;
  final ClientErrorMapper _mapper;

  /// The cached token, read at send time rather than captured: a batch queued
  /// signed-out and flushed signed-in goes out under the user it belongs to.
  final String? Function() _readAccessToken;

  @override
  Future<void> send(ClientErrorBatch batch) {
    final token = _readAccessToken();

    return _clientErrorsApi.send(
      body: _mapper.convert<ClientErrorBatch, ClientErrorBatchRequest>(batch),
      authorization: token == null ? null : 'Bearer $token',
    );
  }
}
