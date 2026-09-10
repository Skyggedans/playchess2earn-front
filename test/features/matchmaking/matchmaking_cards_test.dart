import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/escrow_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/match_found_card.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/matchmaking_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/widgets/searching_card.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

void main() {
  group('searching', () {
    testWidgets('says who else is here and how long they have waited', (
      tester,
    ) async {
      await _pump(
        tester,
        SearchingCard(
          criteria: _criteria,
          pool: const MatchmakingPoolStats(
            searching: 5,
            averageWait: Duration(seconds: 12),
          ),
          isBusy: false,
          onCancel: () {},
        ),
      );

      // The seeker counts themselves in the pool, so five queued is four others.
      expect(find.textContaining('4'), findsWidgets);
      expect(find.textContaining('12'), findsWidgets);
    });

    testWidgets('quotes no average until the pool has paired somebody', (
      tester,
    ) async {
      await _pump(
        tester,
        SearchingCard(
          criteria: _criteria,
          pool: const MatchmakingPoolStats(searching: 3),
          isBusy: false,
          onCancel: () {},
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      expect(find.text(l10n.searching.poolCountOnly(count: 2)), findsOneWidget);
    });

    testWidgets('tells the first arrival they are first', (tester) async {
      // "0 searching" would read as a broken screen; the honest version says
      // the queue is empty and they are the one holding it open.
      await _pump(
        tester,
        SearchingCard(
          criteria: _criteria,
          pool: const MatchmakingPoolStats(searching: 1),
          isBusy: false,
          onCancel: () {},
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      expect(find.text(l10n.searching.poolAlone), findsOneWidget);
    });

    testWidgets('cancelling the search is offered and works', (tester) async {
      var hasCancelled = false;

      await _pump(
        tester,
        SearchingCard(
          criteria: _criteria,
          pool: const MatchmakingPoolStats(searching: 1),
          isBusy: false,
          onCancel: () => hasCancelled = true,
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      await tester.tap(find.text(l10n.searching.cancel));

      expect(hasCancelled, isTrue);
    });

    testWidgets('an in-flight request disables the cancel button', (
      tester,
    ) async {
      var hasCancelled = false;

      await _pump(
        tester,
        SearchingCard(
          criteria: _criteria,
          pool: const MatchmakingPoolStats(searching: 1),
          isBusy: true,
          onCancel: () => hasCancelled = true,
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      await tester.tap(find.text(l10n.searching.cancel), warnIfMissed: false);

      expect(hasCancelled, isFalse);
    });
  });

  group('opponent found', () {
    testWidgets('shows both players, both ratings and both stakes', (
      tester,
    ) async {
      await _pump(
        tester,
        MatchFoundCard(
          criteria: _criteria,
          pairing: _pairing(),
          you: _you,
          isBusy: false,
          onAccept: () {},
          onDecline: () {},
        ),
      );

      expect(find.text('winged004'), findsOneWidget);
      expect(find.text('qwerty56'), findsOneWidget);
      expect(find.text('1486'), findsOneWidget);
      expect(find.text('1269'), findsOneWidget);
    });

    testWidgets('quotes the payout the settlement will pay, not the pot', (
      tester,
    ) async {
      // 10 staked each is a pot of 20, but the winner receives 19.50 after the
      // rake. Promising 20 here would be a number the player never sees.
      await _pump(
        tester,
        MatchFoundCard(
          criteria: _criteria,
          pairing: _pairing(),
          you: _you,
          isBusy: false,
          onAccept: () {},
          onDecline: () {},
        ),
      );

      expect(find.text('19.50'), findsOneWidget);
      expect(find.text('20'), findsNothing);
    });

    testWidgets('accepting and declining both reach the caller', (
      tester,
    ) async {
      var hasAccepted = false;
      var hasDeclined = false;

      await _pump(
        tester,
        MatchFoundCard(
          criteria: _criteria,
          pairing: _pairing(),
          you: _you,
          isBusy: false,
          onAccept: () => hasAccepted = true,
          onDecline: () => hasDeclined = true,
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      await tester.tap(find.text(l10n.found.decline));
      await tester.tap(find.text(l10n.found.accept));

      expect(hasAccepted, isTrue);
      expect(hasDeclined, isTrue);
    });

    testWidgets('counts down towards the server deadline', (tester) async {
      await _pump(
        tester,
        MatchFoundCard(
          criteria: _criteria,
          pairing: _pairing(
            expiresAt: DateTime.now().add(const Duration(seconds: 5)),
          ),
          you: _you,
          isBusy: false,
          onAccept: () {},
          onDecline: () {},
        ),
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );

      // 5 of the 8-second window left.
      expect(bar.value, closeTo(5 / 8, 0.1));
    });

    testWidgets('an expired offer shows an empty bar rather than a negative', (
      tester,
    ) async {
      await _pump(
        tester,
        MatchFoundCard(
          criteria: _criteria,
          pairing: _pairing(
            expiresAt: DateTime.now().subtract(const Duration(seconds: 3)),
          ),
          you: _you,
          isBusy: false,
          onAccept: () {},
          onDecline: () {},
        ),
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );

      expect(bar.value, 0);
      expect(find.text('0:00'), findsNothing);
      expect(find.textContaining('0:00'), findsOneWidget);
    });
  });

  group('stake escrowed', () {
    testWidgets('names the opponent it is waiting on', (tester) async {
      await _pump(
        tester,
        EscrowCard(
          criteria: _criteria,
          pairing: _pairing(youAccepted: true),
          isBusy: false,
          onCancel: () {},
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      expect(
        find.text(l10n.escrow.waiting(nickname: 'qwerty56')),
        findsOneWidget,
      );
    });

    testWidgets('offers a refund, not a bare dismiss', (tester) async {
      // The stake has already moved by this point, so the exit has to say so.
      var hasCancelled = false;

      await _pump(
        tester,
        EscrowCard(
          criteria: _criteria,
          pairing: _pairing(youAccepted: true),
          isBusy: false,
          onCancel: () => hasCancelled = true,
        ),
      );

      final l10n = AppLocale.en.translations.matchmaking;

      await tester.tap(find.text(l10n.escrow.cancel));

      expect(hasCancelled, isTrue);
    });

    testWidgets('shows the escrowed amount', (tester) async {
      await _pump(
        tester,
        EscrowCard(
          criteria: _criteria,
          pairing: _pairing(youAccepted: true),
          isBusy: false,
          onCancel: () {},
        ),
      );

      expect(find.text('10'), findsOneWidget);
    });
  });

  testWidgets('the bar empties over the window the server gave', (
    tester,
  ) async {
    final now = DateTime.now();

    await _pump(
      tester,
      MatchFoundCard(
        criteria: _criteria,
        pairing: _pairing(
          expiresAt: now.add(const Duration(seconds: 12)),
          window: const Duration(seconds: 12),
        ),
        you: _you,
        isBusy: false,
        onAccept: () {},
        onDecline: () {},
      ),
    );

    // A full offer reads as full. It used to divide by a hard-coded 8, so a
    // twelve-second window started the bar already a third gone.
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );

    expect(bar.value, closeTo(1.0, 0.05));
  });

  testWidgets('an opponent who already accepted is worth saying', (
    tester,
  ) async {
    await _pump(
      tester,
      MatchFoundCard(
        criteria: _criteria,
        pairing: _pairing(opponentAccepted: true),
        you: _you,
        isBusy: false,
        onAccept: () {},
        onDecline: () {},
      ),
    );

    expect(
      find.text(
        AppLocale.en.buildSync().matchmaking.found.opponentAccepted(
          nickname: 'qwerty56',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the terms say whether the result moves a rating', (
    tester,
  ) async {
    final terms = AppLocale.en.buildSync().matchmaking.terms;

    await _pump(tester, MatchmakingTerms(criteria: _criteria));

    expect(find.text(terms.rated), findsOneWidget);
  });
}

final _criteria = MatchmakingCriteria(
  bet: Money.fromNum(10, isoCode: 'USDT'),
  variant: .classic,
  timeLimit: .limited,
  side: .random,
  time: const Duration(minutes: 10),
  timeIncrement: const Duration(seconds: 1),
  recordable: false,
);

const _you = User(id: 1, email: 'winged004@example.com', nickname: 'winged004');

MatchmakingPairing _pairing({
  DateTime? expiresAt,
  bool youAccepted = false,
  bool opponentAccepted = false,
  Duration? window,
}) => MatchmakingPairing(
      id: 'p1',
      opponent: const User(
        id: 2,
        email: 'qwerty56@example.com',
        nickname: 'qwerty56',
      ),
      opponentRating: 1269,
      yourRating: 1486,
      bet: Money.fromNum(10, isoCode: 'USDT'),
      payout: Money.fromNum(19.5, isoCode: 'USDT'),
      expiresAt: expiresAt ?? DateTime.now().add(const Duration(seconds: 8)),
      youAccepted: youAccepted,
      opponentAccepted: opponentAccepted,
      window: window,
    );

Future<void> _pump(WidgetTester tester, Widget card) async {
  tester.view.physicalSize = const Size(900, 1400);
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
            body: SingleChildScrollView(child: Center(child: card)),
          ),
        ),
      ),
    ),
  );

  await tester.pump();

}
