import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/recording/data/api/recording_api.dart';

class RecordingRemoteDataSource {
  RecordingRemoteDataSource(this._api, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final RecordingApi _api;
  final CancelToken? _cancelToken;

  Future<String> getRoomToken(String gameId) async {
    final token = (await _api.getRoomToken(
      gameId: gameId,
      cancelToken: _cancelToken,
    )).trim();

    if (token.isEmpty) {
      throw StateError('Recording room token is empty');
    }

    return token;
  }
}
