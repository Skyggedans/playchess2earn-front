import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/standings_rail.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

PuzzlePlayer _player(String nickname, int score) => PuzzlePlayer(
  nickname: nickname,
  score: score,
  solved: score,
  misses: 0,
  combo: 0,
  outcome: .pending,
  payout: 0,
  isYou: false,
);

/// Seven players, `p1` on top, so the paid zone has rows on both sides of it.
final _field = List.generate(
  7,
  (index) => _player('p${index + 1}', 20 - index),
);

PuzzleSession _tournament({List<int>? splitBps}) {
  final now = DateTime(2026, 8, 1, 10);

  return PuzzleSession(
    id: 'tour01',
    mode: .tournament,
    status: .running,
    stake: 5,
    pot: 120,
    seats: 24,
    serverNow: now,
    deadlineAt: now.add(const Duration(minutes: 3)),
    players: _field,
    splitBps: splitBps,
  );
}

/// The field with the viewer in third place, finished or still solving.
PuzzleSession _withYou({bool isFinished = false}) {
  final session = _tournament();

  return session.copyWith(
    players: [
      for (final (index, player) in session.players.indexed)
        index == 2
            ? player.copyWith(isYou: true, isFinished: isFinished)
            : player,
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  PuzzleSession session, {
  VoidCallback? onFinishEarly,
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
                width: 320,
                child: SingleChildScrollView(
                  child: StandingsRail(
                    session: session,
                    onFinishEarly: onFinishEarly,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// The colour [rank]'s number is drawn in: gold inside the paid zone.
Color? _rankColor(WidgetTester tester, String nickname, int rank) {
  final row = find.byKey(ValueKey(nickname));

  return tester
      .widget<Text>(find.descendant(of: row, matching: find.text('$rank')))
      .style
      ?.color;
}

void main() {
  testWidgets('the paid zone is as deep as the server’s split, each paid row '
      'naming its share', (tester) async {
    await _pump(tester, _tournament(splitBps: [5000, 3000, 2000]));

    expect(_rankColor(tester, 'p3', 3), Palette.yellow);
    expect(_rankColor(tester, 'p4', 4), Palette.inkFaint);

    final shares = {'p1': '50%', 'p2': '30%', 'p3': '20%'};

    for (final MapEntry(key: nickname, value: share) in shares.entries) {
      final text = find.descendant(
        of: find.byKey(ValueKey(nickname)),
        matching: find.text(share),
      );

      expect(text, findsOneWidget, reason: nickname);
      expect(tester.widget<Text>(text).style?.color, Palette.yellow);
    }

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('p4')),
        matching: find.textContaining('%'),
      ),
      findsNothing,
    );
  });

  testWidgets('a five-place split pays five rows, the fifth at its own '
      'share', (tester) async {
    await _pump(tester, _tournament(splitBps: [4000, 2500, 1500, 1000, 1000]));

    expect(_rankColor(tester, 'p5', 5), Palette.yellow);
    expect(_rankColor(tester, 'p6', 6), Palette.inkFaint);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('p5')),
        matching: find.text('10%'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a server that sends no split keeps five paid rows and names '
      'no share', (tester) async {
    await _pump(tester, _tournament());

    expect(_rankColor(tester, 'p5', 5), Palette.yellow);
    expect(_rankColor(tester, 'p6', 6), Palette.inkFaint);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('a titled player wears the title badge in their row', (
    tester,
  ) async {
    final session = _tournament();

    await _pump(
      tester,
      session.copyWith(
        players: [
          session.players.first.copyWith(title: 'GM'),
          ...session.players.skip(1),
        ],
      ),
    );

    final badge = find.descendant(
      of: find.byKey(const ValueKey('p1')),
      matching: find.byType(TitleBadge),
    );

    expect(badge, findsOneWidget);
    expect(tester.getSize(badge).width, greaterThan(10));
    expect(find.byType(TitleBadge), findsOneWidget);
  });

  testWidgets('a player still in it can finish early', (tester) async {
    var taps = 0;

    await _pump(tester, _withYou(), onFinishEarly: () => taps++);

    expect(find.text('Finish early'), findsOneWidget);
    expect(find.textContaining('waiting for the others'), findsNothing);

    await tester.tap(find.text('Finish early'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('a player who has finished waits for the others instead', (
    tester,
  ) async {
    await _pump(tester, _withYou(isFinished: true), onFinishEarly: () {});

    final waiting = find.text('Finished — waiting for the others');

    expect(waiting, findsOneWidget);
    expect(tester.getSize(waiting).height, greaterThan(8));
    expect(find.text('Finish early'), findsNothing);
  });
}
