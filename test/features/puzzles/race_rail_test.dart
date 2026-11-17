import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/race_rail.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

PuzzlePlayer _player(String nickname, {int score = 0, bool isYou = false}) =>
    PuzzlePlayer(
      nickname: nickname,
      score: score,
      solved: score,
      misses: 0,
      combo: 0,
      outcome: .pending,
      payout: 0,
      isYou: isYou,
    );

PuzzleSession _race(List<PuzzlePlayer> players, {List<int>? splitBps}) {
  final now = DateTime(2026, 8, 1, 10);

  return PuzzleSession(
    id: 'race01',
    mode: .race,
    status: .running,
    stake: 10,
    pot: 55.2,
    seats: 6,
    serverNow: now,
    deadlineAt: now.add(const Duration(seconds: 90)),
    players: players,
    splitBps: splitBps,
  );
}

/// Pumps the rail at [width] — 320 is the desktop rail column, 358 the phone's
/// 390 less its 16px gutters.
Future<void> _pump(
  WidgetTester tester,
  PuzzleSession session, {
  double width = 320,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: width,
                child: SingleChildScrollView(child: RaceRail(session: session)),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 400));
}

Finder _track(String nickname) => find.byKey(ValueKey('race-track-$nickname'));

Finder _racer(String nickname) => find.byKey(ValueKey('race-racer-$nickname'));

/// How far along its lane [nickname]'s marker sits, 0 at the start line and 1
/// at the far end of the track.
double _progress(WidgetTester tester, String nickname) {
  final track = tester.getRect(_track(nickname));
  final racer = tester.getRect(_racer(nickname));

  return (racer.left - track.left) / track.width;
}

final _field = [
  _player('slow', score: 2),
  _player('winged004', score: 10, isYou: true),
  _player('leader', score: 14),
  _player('mid', score: 5),
];

void main() {
  testWidgets('every player at the table has a lane, best score on top', (
    tester,
  ) async {
    await _pump(tester, _race(_field));

    final tops = [
      'leader',
      'winged004',
      'mid',
      'slow',
    ].map((nickname) => tester.getTopLeft(_track(nickname)).dy).toList();

    expect(tops, orderedEquals([...tops]..sort()));
    expect(tops.toSet().length, 4);
  });

  testWidgets('a marker stands as far along its lane as its score is toward '
      'the race line of 20 points', (tester) async {
    await _pump(tester, _race(_field));

    // The mockup: `left: min(94, points / 20 * 94)%`.
    expect(_progress(tester, 'winged004'), closeTo(10 / 20 * 0.94, 0.01));
    expect(_progress(tester, 'leader'), closeTo(14 / 20 * 0.94, 0.01));
    expect(_progress(tester, 'slow'), closeTo(2 / 20 * 0.94, 0.01));
    expect(find.text('Live race · to 20 pts'), findsOneWidget);
  });

  testWidgets('a field past 20 points stretches the line to the leader rather '
      'than piling everyone at the end', (tester) async {
    await _pump(
      tester,
      _race([
        _player('winged004', score: 15, isYou: true),
        _player('leader', score: 30),
      ]),
    );

    expect(_progress(tester, 'leader'), closeTo(0.94, 0.01));
    expect(_progress(tester, 'winged004'), closeTo(0.47, 0.01));
    expect(find.text('Live race · to 30 pts'), findsOneWidget);
  });

  testWidgets('a nobody-has-scored field starts every marker on the line', (
    tester,
  ) async {
    await _pump(
      tester,
      _race([_player('winged004', isYou: true), _player('rival')]),
    );

    expect(_progress(tester, 'winged004'), closeTo(0, 0.001));
    expect(_progress(tester, 'rival'), closeTo(0, 0.001));
  });

  testWidgets('a new score from the scoreboard moves the marker forward', (
    tester,
  ) async {
    await _pump(tester, _race(_field));

    final before = _progress(tester, 'mid');

    await _pump(
      tester,
      _race([
        ..._field.where((p) => p.nickname != 'mid'),
        _player('mid', score: 9),
      ]),
    );

    expect(_progress(tester, 'mid'), greaterThan(before));
    expect(_progress(tester, 'mid'), closeTo(9 / 20 * 0.94, 0.01));
  });

  testWidgets(
    'the viewer races as a gold knight named You, the rest as pawns',
    (tester) async {
      await _pump(tester, _race(_field));

      // Vector pieces, never Unicode glyphs: those fall back to a colour-emoji
      // font on Chrome and Android and ignore the tint (piece_mark_test).
      final you = tester.widget<PieceMark>(
        find.descendant(
          of: _racer('winged004'),
          matching: find.byType(PieceMark),
        ),
      );

      final rival = tester.widget<PieceMark>(
        find.descendant(of: _racer('leader'), matching: find.byType(PieceMark)),
      );

      expect(you.role, PieceRole.knight);
      expect(you.color, Palette.yellow);
      expect(rival.role, PieceRole.pawn);
      expect(rival.color, isNot(Palette.yellow));

      final name = tester.widget<Text>(find.text('You'));

      expect(name.style?.color, Palette.yellow);
      expect(name.style?.fontWeight, FontWeight.w800);
      expect(find.text('winged004'), findsNothing);
      expect(find.text('leader'), findsOneWidget);
    },
  );

  testWidgets('each lane ends in its player\'s points', (tester) async {
    await _pump(tester, _race(_field));

    for (final player in _field) {
      final points = find.byKey(ValueKey('race-points-${player.nickname}'));

      expect(tester.widget<Text>(points).data, '${player.score}');
      expect(
        tester.getRect(points).left,
        greaterThanOrEqualTo(tester.getRect(_track(player.nickname)).right),
      );
    }
  });

  testWidgets('the clock sits beside the viewer\'s place, P-numbered in the '
      'race\'s green', (tester) async {
    await _pump(tester, _race(_field));

    expect(find.byType(PuzzleClock), findsOneWidget);
    expect(find.text('P2'), findsOneWidget);

    final chip = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('race-place')),
    );

    final border = (chip.decoration as BoxDecoration).border! as Border;

    expect(border.top.color, Palette.green);
    expect(border.top.width, 2);
    expect(tester.widget<Text>(find.text('P2')).style?.color, Palette.green);
  });

  testWidgets('a server that sends no split leaves the mockup’s line under '
      'the lanes', (tester) async {
    await _pump(tester, _race(_field));

    expect(
      find.text('Podium splits the pot — 1st 50% · 2nd 30% · 3rd 20%'),
      findsOneWidget,
    );
  });

  testWidgets('the podium split under the lanes is the one the server pays '
      'by', (tester) async {
    await _pump(tester, _race(_field, splitBps: [6000, 4000]));

    expect(
      find.text('Podium splits the pot — 1st 60% · 2nd 40%'),
      findsOneWidget,
    );
    expect(find.textContaining('3rd'), findsNothing);
  });

  testWidgets('every paid place is named, past the podium too, with its '
      'share to a tenth of a percent', (tester) async {
    await _pump(
      tester,
      _race(_field, splitBps: [3334, 3333, 1250, 1000, 1083]),
    );

    expect(
      find.text(
        'Podium splits the pot — 1st 33.3% · 2nd 33.3% · 3rd 12.5% · '
        '4th 10% · 5th 10.8%',
      ),
      findsOneWidget,
    );
  });

  for (final width in [320.0, 358.0]) {
    testWidgets('at ${width.toInt()}px a lane is a 64px name, a 22px track and '
        'a 28px score', (tester) async {
      await _pump(tester, _race(_field), width: width);

      final track = tester.getSize(_track('leader'));
      final name = tester.getSize(
        find.byKey(const ValueKey('race-name-leader')),
      );
      final points = tester.getSize(
        find.byKey(const ValueKey('race-points-leader')),
      );

      expect(track.height, 22);
      expect(name.width, 64);
      expect(points.width, 28);
      final lane = tester.getSize(find.byKey(const ValueKey('leader')));

      // The lane fills the card inside its 18px padding and 1px border, and
      // the track takes what the name, the score and two 8px gaps leave.
      expect(lane.width, closeTo(width - 38, 0.5));
      expect(track.width, closeTo(lane.width - 64 - 28 - 16, 0.5));
      expect(tester.getSize(_racer('leader')).height, lessThanOrEqualTo(22));
      expect(tester.takeException(), isNull);
    });
  }
}
