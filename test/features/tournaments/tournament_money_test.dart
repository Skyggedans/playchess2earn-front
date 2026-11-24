import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_join_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/pool_meter.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// What the player is shown before an entry fee leaves their balance, and what
/// the pool claims while it is still filling.
void main() {
  group('the join confirmation', () {
    testWidgets('names the fee it is about to take', (tester) async {
      await _pumpJoin(tester, fee: 10, availableUsd: 100);

      expect(find.text('Join for 10'), findsOneWidget);
    });

    testWidgets('offers a top-up instead when the balance falls short', (
      tester,
    ) async {
      await _pumpJoin(tester, fee: 10, availableUsd: 4);

      expect(find.text('Add funds to join'), findsOneWidget);
      expect(find.text('Join for 10'), findsNothing);
    });

    testWidgets('exactly the fee is enough', (tester) async {
      await _pumpJoin(tester, fee: 10, availableUsd: 10);

      expect(find.text('Join for 10'), findsOneWidget);
    });

    testWidgets('says the fee is held rather than spent', (tester) async {
      await _pumpJoin(tester, fee: 10, availableUsd: 100);

      expect(find.textContaining('escrow'), findsOneWidget);
    });
  });

  group('the pool meter', () {
    testWidgets('shows what a full field would build', (tester) async {
      // 400 × 10 less the 12% house cut.
      await _pumpMeter(tester, entryFee: 10, playerCount: 254, maxPlayers: 400);

      expect(find.text('Full pool: 3,520'), findsOneWidget);
    });

    testWidgets('shows how full the field is', (tester) async {
      await _pumpMeter(tester, entryFee: 10, playerCount: 254, maxPlayers: 400);

      expect(find.text('254 / 400 entries × 10'), findsOneWidget);
    });

    testWidgets('says nothing at all about a guaranteed fund', (tester) async {
      // A funded pool does not grow, so a meter would be a lie about it.
      await _pumpMeter(
        tester,
        entryFee: 0,
        playerCount: 10,
        maxPlayers: 100,
        model: TournamentPrizeModel.funded,
      );

      expect(find.textContaining('Full pool'), findsNothing);
    });
  });
}

Future<void> _pumpJoin(
  WidgetTester tester, {
  required double fee,
  required double availableUsd,
}) async {
  await _pump(
    tester,
    TournamentJoinDialog(tournament: _tournament(entryFee: fee)),
    availableUsd: availableUsd,
  );
}

Future<void> _pumpMeter(
  WidgetTester tester, {
  required double entryFee,
  required int playerCount,
  required int maxPlayers,
  TournamentPrizeModel model = TournamentPrizeModel.paidEntry,
}) async {
  await _pump(
    tester,
    PoolMeter(
      tournament: _tournament(
        entryFee: entryFee,
        playerCount: playerCount,
        maxPlayers: maxPlayers,
        model: model,
      ),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double availableUsd = 100,
}) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Tournament _tournament({
  double entryFee = 0,
  int playerCount = 12,
  int maxPlayers = 100,
  TournamentPrizeModel model = TournamentPrizeModel.paidEntry,
}) {
  final now = DateTime.utc(2026, 8, 5, 18);

  return Tournament(
    id: 'tourney000001',
    name: 'Friday Night Blitz',
    slug: 'fnb9xk2',
    visibility: TournamentVisibility.public,
    status: TournamentStatus.scheduled,
    source: TournamentSource.community,
    organizer: const TournamentOrganizer(nickname: 'organizer'),
    variant: GameVariant.classic,
    speed: GameSpeedClass.blitz,
    timeBaseMs: 180000,
    timeIncrementMs: 0,
    startsAt: now.add(const Duration(hours: 1)),
    endsAt: now.add(const Duration(hours: 2)),
    durationMins: 60,
    playerCount: playerCount,
    maxPlayers: maxPlayers,
    minPlayers: 2,
    boardsLive: 0,
    isRated: true,
    allowsVoice: true,
    recordingMode: TournamentRecordingMode.off,
    isClubOnly: false,
    minGamesPlayed: 0,
    minReputation: 0,
    prize: TournamentPrizePool(
      model: model,
      pool: entryFee * playerCount * 0.88,
      entryFee: entryFee,
      rakeBps: 1200,
      places: const [],
      sponsorBoost: 0,
      isEscrowed: true,
      isPaidOut: false,
    ),
    serverNow: now,
  );
}
