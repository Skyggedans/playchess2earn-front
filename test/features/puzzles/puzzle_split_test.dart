import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

/// The pot split a ranked field is paid by is the server's configured one
/// (EG-766): it rides on the session and on the mode card as `splitBps`, basis
/// points per paid place, and a server that predates it sends nothing.
Map<String, dynamic> _sessionJson({List<int>? splitBps}) => {
  'id': 'race01',
  'mode': 'RACE',
  'status': 'RUNNING',
  'stake': 10.0,
  'pot': 55.2,
  'seats': 6,
  'serverNow': 1735689600000,
  'players': <Map<String, dynamic>>[],
  'splitBps': ?splitBps,
};

Map<String, dynamic> _modeJson({List<int>? splitBps}) => {
  'key': 'RACE',
  'seats': 6,
  'stakes': <double>[5, 10, 25],
  'rakeBps': 800,
  'available': true,
  'splitBps': ?splitBps,
};

void main() {
  test('a race session carries the server’s split, best place first', () {
    final model = PuzzleSessionModel.fromJson(
      _sessionJson(splitBps: [5000, 3000, 2000]),
    );

    expect(puzzleSessionModelToEntity(model).splitBps, [5000, 3000, 2000]);
  });

  test('a session from a server that predates the split has none', () {
    final model = PuzzleSessionModel.fromJson(_sessionJson());

    expect(puzzleSessionModelToEntity(model).splitBps, isNull);
  });

  test('a mode card carries its split across', () {
    final model = PuzzleModeInfoModel.fromJson(
      _modeJson(splitBps: [4000, 2500, 1500, 1000, 1000]),
    );

    expect(puzzleModesToEntities([model]).single.splitBps, [
      4000,
      2500,
      1500,
      1000,
      1000,
    ]);
  });

  test('a mode card from an older server has no split', () {
    final model = PuzzleModeInfoModel.fromJson(_modeJson());

    expect(puzzleModesToEntities([model]).single.splitBps, isNull);
  });

  test('a scoreboard broadcast keeps the split the snapshot carried', () {
    // The broadcast is a partial view with no terms on it; folding one over
    // the REST session must not blank the rail's shares.
    final current = puzzleSessionModelToEntity(
      PuzzleSessionModel.fromJson(_sessionJson(splitBps: [6000, 4000])),
    );

    const update = PuzzleSessionStompModel(
      id: 'race01',
      mode: .RACE,
      status: .RUNNING,
      seats: 6,
      seatsTaken: 2,
      serverNow: 1735689605000,
      players: [],
    );

    expect(puzzleStompModelToSession(update, current).splitBps, [6000, 4000]);
  });

  test('basis points print as a percentage with at most one decimal', () {
    expect(puzzleShare(5000), '50%');
    expect(puzzleShare(2000), '20%');
    expect(puzzleShare(10000), '100%');
    expect(puzzleShare(1250), '12.5%');
    expect(puzzleShare(3333), '33.3%');
    expect(puzzleShare(3334), '33.3%');
    expect(puzzleShare(6667), '66.7%');
    expect(puzzleShare(5), '0.1%');
    expect(puzzleShare(0), '0%');
  });
}
