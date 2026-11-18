import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/maintenance/integration/pages.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/maintenance/presentation/widgets/paused_game_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _pausedGame = MaintenancePausedGame(
  gameId: 'g-1',
  opponentNickname: 'qwerty56',
  fen:
      'r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 0 14',
  moveNumber: 14,
  whiteClockSeconds: 1734,
  blackClockSeconds: 1788,
  stakeUsd: 10,
);

Future<void> _pump(
  WidgetTester tester, {
  required MaintenanceKind kind,
  MaintenanceStatus? status,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: MaintenancePage(kind: kind, status: status),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  final copy = t.maintenance;

  /// The legend of the whole error-screen set: money emergencies answer
  /// "where's my money" first. Both walls must, whatever else they can say.
  group('both walls', () {
    for (final (label, kind) in [
      ('scheduled', MaintenanceKind.scheduled),
      ('unreachable', MaintenanceKind.unreachable),
    ]) {
      testWidgets('$label answers "where is my money" first', (tester) async {
        await _pump(tester, kind: kind);

        expect(
          find.textContaining(copy.money.title, findRichText: true),
          findsOneWidget,
        );
      });

      testWidgets('$label states the 24-hour guarantee', (tester) async {
        await _pump(tester, kind: kind);

        expect(
          find.textContaining(copy.games.guaranteeTitle, findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining(copy.games.pausedTitle, findRichText: true),
          findsOneWidget,
        );
      });
    }
  });

  group('a scheduled outage', () {
    testWidgets('names the time it will be back, and the wait', (tester) async {
      await _pump(
        tester,
        kind: .scheduled,
        status: MaintenanceStatus(
          enabled: true,
          backAt: DateTime(2026, 8, 25, 6, 30),
          etaMinutes: 25,
        ),
      );

      expect(find.textContaining('06:30', findRichText: true), findsOneWidget);
      expect(find.textContaining('25', findRichText: true), findsWidgets);
    });

    /// Work overruns. Saying "about 0 min" would be worse than saying nothing.
    testWidgets('never counts down past zero', (tester) async {
      await _pump(
        tester,
        kind: .scheduled,
        status: MaintenanceStatus(
          enabled: true,
          backAt: DateTime(2026, 8, 25, 6, 30),
          etaMinutes: 0,
        ),
      );

      expect(
        find.textContaining(copy.scheduled.etaImminent, findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('promises nothing when nothing was promised', (tester) async {
      await _pump(
        tester,
        kind: .scheduled,
        status: const MaintenanceStatus(enabled: true),
      );

      expect(
        find.textContaining(copy.scheduled.backSoon, findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('shows the viewer their own frozen board', (tester) async {
      await _pump(
        tester,
        kind: .scheduled,
        status: const MaintenanceStatus(enabled: true, pausedGame: _pausedGame),
      );

      expect(find.byType(PausedGameCard), findsOneWidget);
      expect(
        find.textContaining('qwerty56', findRichText: true),
        findsOneWidget,
      );
      // 1734s and 1788s, frozen where they stopped.
      expect(find.textContaining('28:54', findRichText: true), findsOneWidget);
      expect(find.textContaining('29:48', findRichText: true), findsOneWidget);
    });

    testWidgets('shows no board when the viewer has no game', (tester) async {
      await _pump(
        tester,
        kind: .scheduled,
        status: const MaintenanceStatus(enabled: true),
      );

      expect(find.byType(PausedGameCard), findsNothing);
    });
  });

  group('an unreachable platform', () {
    /// A platform we cannot reach has made no promise, and dressing the screen
    /// up as "back at 06:30" would invent one.
    testWidgets('promises no time at all', (tester) async {
      await _pump(tester, kind: .unreachable);

      expect(find.text(copy.unreachable.title), findsOneWidget);
      expect(
        find.textContaining(copy.scheduled.tag, findRichText: true),
        findsNothing,
      );
      expect(find.byType(PausedGameCard), findsNothing);
    });

    testWidgets('offers a way to ask again', (tester) async {
      await _pump(tester, kind: .unreachable);

      expect(find.text(copy.unreachable.retry), findsOneWidget);
    });

    testWidgets('the scheduled wall does not offer one', (tester) async {
      await _pump(tester, kind: .scheduled);

      expect(find.text(copy.unreachable.retry), findsNothing);
    });
  });

  testWidgets('a paused crazyhouse game keeps its hands beside the board', (
    tester,
  ) async {
    // Seen from black: white's hand goes above the thumbnail, black's below.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) => Future.value(null)),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: PausedGameCard(
                game: _pausedGame.copyWith(
                  fen:
                      'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3',
                  viewerSide: .black,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final board = tester.getRect(find.byType(cg.StaticChessboard));

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byKey(E2eKeys.pocketSlot('white', 'pawn'))).bottom,
      lessThanOrEqualTo(board.top),
    );
    expect(
      tester.getRect(find.byKey(E2eKeys.pocketSlot('black', 'pawn'))).top,
      greaterThanOrEqualTo(board.bottom),
    );
  });

  testWidgets('the footer writes to info@ and links no status page', (
    tester,
  ) async {
    await _pump(tester, kind: .unreachable);

    expect(find.text('info@playinchess.com'), findsOneWidget);
    expect(find.textContaining('support@'), findsNothing);
    expect(find.textContaining('status.'), findsNothing);
  });
}
