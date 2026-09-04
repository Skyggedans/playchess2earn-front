import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

/// Records the query the repository actually put on the wire. Units and
/// spellings are the whole risk here: a Duration is milliseconds on this API,
/// and the enums travel as the backend's own names.
class _RecordingApi implements LobbyApi {
  Map<String, Object?> query = const {};

  @override
  Future<LobbyResponse> getGames({
    GameModelStatus? status,
    String? owner,
    int? page,
    int? size,
    String? sort,
    String? variant,
    String? speed,
    int? time,
    int? timeIncrement,
    double? bet,
    bool? recordable,
    dynamic cancelToken,
  }) async {
    query = {
      'variant': variant,
      'speed': speed,
      'time': time,
      'timeIncrement': timeIncrement,
      'bet': bet,
      'recordable': recordable,
    };

    // The query is the whole subject; building a page to decode afterwards
    // would only be testing the pagination model.
    throw _Recorded();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// Thrown once the query has been captured.
class _Recorded implements Exception {}

Future<Map<String, Object?>> _queryFor(LobbyFilter filter) async {
  final api = _RecordingApi();

  try {
    await LobbyRepositoryImpl(
      remoteDataSource: LobbyRemoteDataSource(api),
    ).getGames(filter: filter);
  } on _Recorded {
    // Expected: the wire call is what this asserts on.
  }

  return api.query;
}

void main() {
  group('the lobby filter', () {
    test('asks nothing when nothing is set', () async {
      final query = await _queryFor(const LobbyFilter());

      expect(query.values.every((value) => value == null), isTrue);
    });

    test('sends a time control in the units the column holds', () async {
      final query = await _queryFor(
        const LobbyFilter(
          time: Duration(minutes: 3),
          timeIncrement: Duration(seconds: 2),
        ),
      );

      expect(query['time'], 180000);
      expect(query['timeIncrement'], 2000);
    });

    test('sends a variant under the name the backend answers to', () async {
      final query = await _queryFor(const LobbyFilter(variant: .crazyHouse));

      expect(query['variant'], 'CRAZY_HOUSE');
    });

    test('sends a speed as the range question it is', () async {
      final query = await _queryFor(const LobbyFilter(speed: .blitz));

      expect(query['speed'], 'BLITZ');
      // Not as a time control: "any blitz game" is not "3+2".
      expect(query['time'], isNull);
    });

    test('sends both halves of a video question, false included', () async {
      expect(
        (await _queryFor(const LobbyFilter(isRecordable: false)))['recordable'],
        isFalse,
      );
      expect(
        (await _queryFor(const LobbyFilter(isRecordable: true)))['recordable'],
        isTrue,
      );
    });
  });

  group('the filter badge', () {
    test('counts nothing when nothing is asked', () {
      expect(const LobbyFilter().activeCount, 0);
      expect(const LobbyFilter().isEmpty, isTrue);
    });

    test('counts a time control once, however it was expressed', () {
      // Base and increment are one control; "2" beside the gear for a single
      // 3+2 would read as two separate filters.
      const filter = LobbyFilter(
        time: Duration(minutes: 3),
        timeIncrement: Duration(seconds: 2),
      );

      expect(filter.activeCount, 1);
    });

    test('counts each distinct question', () {
      const filter = LobbyFilter(
        variant: .classic,
        stake: 25,
        isRecordable: true,
      );

      expect(filter.activeCount, 3);
      expect(filter.isEmpty, isFalse);
    });
  });
}
