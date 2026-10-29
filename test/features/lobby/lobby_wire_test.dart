import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';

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

/// Sends [call] through the real repository, data source and retrofit client,
/// and hands back the one request that reached the wire.
Future<RequestOptions> _send(
  Future<Object?> Function(LobbyRepositoryImpl lobby) call,
) async {
  final adapter = _RecordingAdapter();
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = adapter;

  final lobby = LobbyRepositoryImpl(
    remoteDataSource: LobbyRemoteDataSource(LobbyApi(dio)),
  );

  await expectLater(call(lobby), throwsA(isA<DioException>()));

  return adapter.sent.single;
}

Map<String, dynamic> _body(RequestOptions sent) =>
    sent.data as Map<String, dynamic>;

final _draft = Game.smartDefaults().copyWith(recordable: true);

void main() {
  group('creating a game', () {
    /// The server reads the declaration from the create's body and stores the
    /// sources the seat must keep live: camera and microphone, and the screen
    /// when the browser said it can share one.
    test('a recorded create declares the screen in its body', () async {
      final sent = await _send(
        (lobby) => lobby.createGame(_draft, screenCapable: true),
      );

      expect(_body(sent)['screenCapable'], isTrue);
    });

    /// Off and undeclared send nothing, so an older server never sees a field
    /// it does not know, and a null never reads as "cannot share a screen".
    test('an unrecorded create leaves the declaration out', () async {
      final sent = await _send(
        (lobby) => lobby.createGame(_draft.copyWith(recordable: false)),
      );

      expect(_body(sent).containsKey('screenCapable'), isFalse);
    });
  });

  group('accepting a game', () {
    /// The accept has no body, so the declaration travels as its query
    /// parameter — false included, which is a declaration and not an absence.
    test(
      'a recorded accept declares the screen as a query parameter',
      () async {
        final sent = await _send(
          (lobby) => lobby.acceptGame('g1', screenCapable: false),
        );

        expect(sent.path, '/lobby/g1/accept');
        expect(sent.queryParameters['screenCapable'], isFalse);
      },
    );

    test('an accept with nothing to declare sends no parameter', () async {
      final sent = await _send((lobby) => lobby.acceptGame('g1'));

      expect(sent.path, '/lobby/g1/accept');
      expect(sent.queryParameters.containsKey('screenCapable'), isFalse);
    });
  });
}
