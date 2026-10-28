import 'dart:convert';

import 'package:playchess2earn/src/core/diagnostics/page_beacon.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/diagnostics/page_beacon_web.dart';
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
    required this._beaconUrl,
  });

  final ClientErrorsApi _clientErrorsApi;
  final ClientErrorMapper _mapper;

  /// The endpoint spelled out, because a beacon goes out through the browser
  /// rather than through Dio and has no base URL to inherit.
  final String _beaconUrl;

  /// The cached token, read at send time rather than captured: a batch queued
  /// signed-out and flushed signed-in goes out under the user it belongs to.
  final String? Function() _readAccessToken;

  @override
  bool sendByBeacon(ClientErrorBatch batch) => sendTextBeacon(
    _beaconUrl,
    jsonEncode(
      _mapper
          .convert<ClientErrorBatch, ClientErrorBatchRequest>(batch)
          .toJson(),
    ),
  );

  @override
  Future<void> send(ClientErrorBatch batch) {
    final token = _readAccessToken();

    return _clientErrorsApi.send(
      body: _mapper.convert<ClientErrorBatch, ClientErrorBatchRequest>(batch),
      authorization: token == null ? null : 'Bearer $token',
    );
  }
}
