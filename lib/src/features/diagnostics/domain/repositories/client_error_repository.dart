import 'package:playchess2earn/src/features/diagnostics/domain/entities/client_error_batch.dart';

abstract interface class ClientErrorRepository {
  Future<void> send(ClientErrorBatch batch);
}
