import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/api/matchmaking_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/matchmaking_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/repositories/matchmaking_repository_impl.dart';

/// The server as far as these tests ask it: whatever reaches the wire is kept,
/// and every answer is a 500, so nothing comes back to be decoded and only the
/// request is under test.
class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);

    return ResponseBody.fromString('', 500);
  }

  @override
  void close({bool force = false}) {}
}

/// Starts a search on [draft] through the real repository, data source and
/// retrofit client, and hands back the body that reached the wire.
Future<Map<String, dynamic>> _search(Game draft, {bool? screenCapable}) async {
  final adapter = _RecordingAdapter();
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = adapter;

  final matchmaking = MatchmakingRepositoryImpl(
    remoteDataSource: MatchmakingRemoteDataSource(MatchmakingApi(dio)),
  );

  await expectLater(
    matchmaking.startSearch(draft, screenCapable: screenCapable),
    throwsA(isA<DioException>()),
  );

  final sent = adapter.sent.single;

  expect(sent.path, '/matchmaking');

  return sent.data as Map<String, dynamic>;
}

final _draft = Game.smartDefaults().copyWith(recordable: true);

void main() {
  /// A search is a seat like a create or an accept: the matched game's sources
  /// are the ones each side declared when it entered the queue.
  test('a recorded search declares the screen in its body', () async {
    final body = await _search(_draft, screenCapable: true);

    expect(body['screenCapable'], isTrue);
  });

  test('an unrecorded search leaves the declaration out', () async {
    final body = await _search(_draft.copyWith(recordable: false));

    expect(body.containsKey('screenCapable'), isFalse);
  });
}
