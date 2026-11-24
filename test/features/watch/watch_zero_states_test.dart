import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:playchess2earn/src/features/watch/application/tournaments_adapter.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/blocks.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';

/// The Watch hub at a quiet moment (EG-826): calm copy rather than a money
/// pitch, counts that read well at zero, and a schedule whose names fit a
/// phone.
final _serverNow = DateTime.utc(2026, 11, 24, 3);

TournamentCard _card({required String name, double prizePool = 1200}) =>
    TournamentCard(
      id: 't1',
      name: name,
      slug: 't1',
      visibility: .public,
      status: .scheduled,
      source: .platform,
      variant: .classic,
      speed: .bullet,
      timeBaseMs: 60000,
      timeIncrementMs: 0,
      startsAt: DateTime.utc(2026, 11, 24, 6),
      endsAt: DateTime.utc(2026, 11, 24, 7),
      durationMins: 60,
      playerCount: 12,
      maxPlayers: 200,
      prizeModel: .free,
      entryFee: 0,
      prizePool: prizePool,
      prizes: const [],
      minReputation: 0,
      recordingMode: .off,
      isRated: true,
      isJoined: false,
      isReminded: false,
      serverNow: _serverNow,
    );

Future<void> _pumpHeader(WidgetTester tester, double width, int count) =>
    pumpAtWidth(
      tester,
      width,
      SingleChildScrollView(
        child: WatchHeader(
          liveCount: count,
          accent: const Color(0xFFFFC94D),
          onTweaks: () {},
        ),
      ),
    );

Future<void> _pumpQuiet(
  WidgetTester tester,
  double width, {
  int liveCount = 0,
  List<TournamentCard> schedule = const [],
}) => pumpAtWidth(
  tester,
  width,
  SingleChildScrollView(child: QuietPanel(liveCount: liveCount)),
  scope: (shell) => ProviderScope(
    retry: (_, _) => null,
    overrides: [
      currentUserProvider.overrideWith((ref) async => null),
      nextTournamentsProvider.overrideWith((ref) async => schedule),
    ],
    child: shell,
  ),
);

void main() {
  setUpAll(loadBundledFonts);

  group('the masthead', () {
    testWidgets('the lede is calm, with no money pitch', (tester) async {
      await _pumpHeader(tester, 1440, 3);

      final lede = find.textContaining('follow every move');

      expect(lede, findsOneWidget);

      final text = (tester.widget<Text>(lede).data ?? '').toLowerCase();

      for (final word in ['money', 'stakes', 'pot', 'battle']) {
        expect(text.contains(word), isFalse, reason: 'the lede says "$word"');
      }
    });

    testWidgets('no live board reads as none, not as zero', (tester) async {
      await _pumpHeader(tester, 390, 0);

      expect(find.text('No live games right now'), findsOneWidget);
      expect(find.textContaining('0 live'), findsNothing);
    });

    testWidgets('one live board is singular', (tester) async {
      await _pumpHeader(tester, 390, 1);

      expect(find.text('1 live board'), findsOneWidget);
    });

    testWidgets('several live boards are plural', (tester) async {
      await _pumpHeader(tester, 1440, 3);

      expect(find.text('3 live boards'), findsOneWidget);
    });
  });

  group('the quiet panel', () {
    testWidgets('with nothing live it says so rather than "only 0"', (
      tester,
    ) async {
      await _pumpQuiet(tester, 390);

      expect(
        find.text('Quiet hours — no live games right now'),
        findsOneWidget,
      );
      expect(find.textContaining('only 0'), findsNothing);
      expect(find.textContaining('money'), findsNothing);
    });

    testWidgets('one board live reads in the singular', (tester) async {
      await _pumpQuiet(tester, 390, liveCount: 1);

      expect(find.text('Quiet hours — 1 board live'), findsOneWidget);
    });

    for (final width in [390.0, 1440.0]) {
      testWidgets(
        'at $width a long tournament name is shown, not cut to "Ho…"',
        (tester) async {
          const name = 'Hourly Bullet Arena Championship';

          await _pumpQuiet(tester, width, schedule: [_card(name: name)]);

          expect(tester.takeException(), isNull);

          final finder = find.text(name);

          expect(finder, findsOneWidget);
          expect(
            tester.renderObject<RenderParagraph>(finder).didExceedMaxLines,
            isFalse,
            reason: 'the name is cut off',
          );
        },
      );

      testWidgets('at $width a zero prize is not shown as 0', (tester) async {
        await _pumpQuiet(
          tester,
          width,
          schedule: [_card(name: 'Hourly Bullet', prizePool: 0)],
        );

        expect(find.byType(CoinAmount), findsNothing);
      });
    }

    testWidgets('a real prize is still shown where there is room', (
      tester,
    ) async {
      await _pumpQuiet(tester, 1440, schedule: [_card(name: 'Hourly Bullet')]);

      expect(find.byType(CoinAmount), findsOneWidget);
    });
  });
}
