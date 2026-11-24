import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_session_realtime_datasource.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzle_session_page.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/fair_play_consent_fixture.dart';

const _id = 'sess01';

final _now = DateTime(2026, 8, 1, 10);

/// A finished rush run at a stake of 10 — the one Play again restarts.
PuzzleSession _finished() => PuzzleSession(
  id: _id,
  mode: .rush,
  status: .finished,
  stake: 10,
  pot: 10,
  seats: 1,
  serverNow: _now,
  players: const [
    PuzzlePlayer(
      nickname: 'winged004',
      score: 0,
      solved: 0,
      misses: 3,
      combo: 0,
      outcome: .lost,
      payout: 0,
      isYou: true,
    ),
  ],
);

class _FakeRepository implements PuzzlesRepository {
  int startCalls = 0;

  @override
  Future<PuzzleSession> getSession(String sessionId) async => _finished();

  @override
  Future<PuzzleSession> startSession({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  }) async {
    startCalls++;

    return _finished();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SilentRealtime implements PuzzleSessionRealtimeDataSource {
  @override
  Stream<PuzzleSessionStompModel> watchSession() => const Stream.empty();
}

/// The finished run's page, with [balance] and [consent] behind it.
Future<void> _pump(
  WidgetTester tester,
  _FakeRepository repository, {
  required Future<WalletBalance> Function(Ref ref) balance,
  required FakeFairPlayConsentRepository consent,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        puzzlesRepositoryProvider.overrideWithValue(repository),
        puzzleSessionRealtimeProvider(_id).overrideWithValue(_SilentRealtime()),
        currentUserProvider.overrideWith((ref) async => null),
        boardPreferencesProvider.overrideWith(
          (ref) => (premove: false, autoQueen: true),
        ),
        walletBalanceProvider.overrideWith(balance),
        fairPlayConsentRepositoryProvider.overrideWithValue(consent),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: PuzzleSessionPage(sessionId: _id)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets(
    'play again on a balance still on its way asks the server for the next '
    'run rather than sending the player to add funds',
    (tester) async {
      final repository = _FakeRepository();

      await _pump(
        tester,
        repository,
        balance: (ref) => Completer<WalletBalance>().future,
        consent: FakeFairPlayConsentRepository(initial: consentedFixture),
      );

      await tester.tap(find.text('Play again'));
      await tester.pump(const Duration(milliseconds: 16));

      expect(repository.startCalls, 1);
    },
  );

  testWidgets(
    'a paid play again from a player who never agreed to the fair-play checks '
    'asks first and starts nothing (EG-825)',
    (tester) async {
      final repository = _FakeRepository();

      await _pump(
        tester,
        repository,
        balance: (ref) async => const WalletBalance(
          availableUsd: 100,
          pendingUsd: 0,
          currency: 'USD',
        ),
        consent: FakeFairPlayConsentRepository(),
      );

      await tester.tap(find.text('Play again'));
      await tester.pumpAndSettle();

      expect(
        find.text(AppLocale.en.buildSync().fairPlay.consent.title),
        findsOneWidget,
      );
      expect(repository.startCalls, 0);
    },
  );
}
