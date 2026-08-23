import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/watch/data/api/watch_api.dart';
import 'package:playchess2earn/src/features/watch/data/mappers/watch_mapper.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';

class WatchRepositoryImpl implements WatchRepository {
  WatchRepositoryImpl({required this._api, this._cancelToken});

  final WatchApi _api;
  final CancelToken? _cancelToken;

  @override
  Future<WatchHighlights> getHighlights() async {
    final response = await _api.getHighlights(cancelToken: _cancelToken);

    return watchHighlightsModelToWatchHighlights(response);
  }
}
