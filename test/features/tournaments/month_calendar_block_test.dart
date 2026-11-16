import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/month_calendar_block.dart';

final _from = DateTime(2026, 11);
final _to = DateTime(2026, 12);

/// A day of house arenas as the stand serves it: 23 events over more time
/// controls than a cell has rows for.
final _busy = TournamentDay(
  date: DateTime(2026, 11, 12),
  total: 23,
  bySpeed: const [
    TournamentDayBucket(
      speed: .blitz,
      timeBaseMs: 180000,
      timeIncrementMs: 2000,
      count: 7,
    ),
    TournamentDayBucket(
      speed: .bullet,
      timeBaseMs: 60000,
      timeIncrementMs: 0,
      count: 6,
    ),
    TournamentDayBucket(
      speed: .blitz,
      timeBaseMs: 300000,
      timeIncrementMs: 0,
      count: 5,
    ),
    TournamentDayBucket(
      speed: .rapid,
      timeBaseMs: 600000,
      timeIncrementMs: 0,
      count: 5,
    ),
  ],
  isJoined: true,
  isSponsored: false,
);

/// The month view's cell.
void main() {
  testWidgets('a busy day keeps everything inside its cell', (tester) async {
    // The cell is a fixed height. With the count line, three time-control
    // rows and the link it needed more than it had, and "All 23 per day" was
    // drawn across the bottom border.
    await _pump(tester, [_busy]);

    expect(tester.takeException(), isNull);

    final link = tester.getRect(find.text('All 23 →'));
    final cell = tester.getRect(
      find
          .ancestor(of: find.text('All 23 →'), matching: find.byType(InkWell))
          .first,
    );

    expect(link.bottom, lessThanOrEqualTo(cell.bottom));
  });

  testWidgets('the time controls are written in a colour the cell shows', (
    tester,
  ) async {
    // They were in the badge token's own colour, which is the ink for a gold
    // fill — dark on the navy cell.
    await _pump(tester, [_busy]);

    final label = tester.widget<Text>(find.text('3+2'));

    expect(label.style?.color, isNot(Palette.onPrimary));
  });

  testWidgets('counts the day once, in words that agree with the number', (
    tester,
  ) async {
    await _pump(tester, [
      _busy,
      TournamentDay(
        date: DateTime(2026, 11, 11),
        total: 1,
        bySpeed: const [
          TournamentDayBucket(
            speed: .rapid,
            timeBaseMs: 600000,
            timeIncrementMs: 0,
            count: 1,
          ),
        ],
        isJoined: false,
        isSponsored: false,
      ),
    ]);

    expect(find.text('23 events'), findsOneWidget);
    expect(find.text('1 event'), findsOneWidget);
    expect(find.textContaining('(s)'), findsNothing);
  });

  testWidgets('on a phone a day is a compact cell: the date and a dot with '
      'the count', (tester) async {
    // A seventh of a phone is ~55 px. The desktop cell's time-control rows
    // were squeezed into it until nothing in them could be read.
    await _pump(tester, [_busy], width: 390);

    expect(tester.takeException(), isNull);

    final cell = find.byKey(const ValueKey('month-cell-2026-11-12'));

    expect(cell, findsOneWidget);
    expect(find.text('3+2'), findsNothing);
    expect(find.text('All 23 →'), findsNothing);

    final count = find.descendant(of: cell, matching: find.text('23'));

    expect(count, findsOneWidget);

    final box = tester.getRect(cell);
    final number = tester.getRect(count);

    expect(number.right, lessThanOrEqualTo(box.right));
    expect(number.bottom, lessThanOrEqualTo(box.bottom));
    // Compact, but still something a thumb can hit.
    expect(box.height, greaterThanOrEqualTo(44));
    expect(box.height, lessThan(120));
  });

  testWidgets('the phone cell still opens the day', (tester) async {
    await _pump(tester, [_busy], width: 390);

    final cell = find.byKey(const ValueKey('month-cell-2026-11-12'));

    expect(
      find.descendant(of: cell, matching: find.byType(InkWell)),
      findsOneWidget,
    );
  });
}

Future<void> _pump(
  WidgetTester tester,
  List<TournamentDay> days, {
  double width = 1400,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tournamentCalendarProvider.overrideWith((ref, range) async => days),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MonthCalendarBlock(from: _from, to: _to),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}
