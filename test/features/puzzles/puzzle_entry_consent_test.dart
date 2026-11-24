import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/start_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/puzzle_entry_dialog.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/fair_play_consent_fixture.dart';

final _consent = AppLocale.en.buildSync().fairPlay.consent;

const _duel = PuzzleModeInfo(
  key: PuzzleMode.duel,
  seats: 2,
  stakes: [5, 10, 25],
  rakeBps: 600,
  isAvailable: true,
);

/// Records each start the dialog asks for, then stops: the dialog navigates on
/// success, which this test has no route for.
class _RecordingStart extends StartPuzzleSessionUseCase {
  _RecordingStart({this.failure}) : super(repository: _NoRepository());

  final Object? failure;

  int calls = 0;

  @override
  Future<PuzzleSession> call({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  }) async {
    calls++;

    throw failure ?? const _Stop();
  }
}

class _Stop implements Exception {
  const _Stop();
}

class _NoRepository implements PuzzlesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('not used');
}

Future<void> _pump(
  WidgetTester tester, {
  required _RecordingStart start,
  required FakeFairPlayConsentRepository consent,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => const WalletBalance(
            availableUsd: 100,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        startPuzzleSessionUseCaseProvider.overrideWith((ref) => start),
        fairPlayConsentRepositoryProvider.overrideWithValue(consent),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: PuzzleEntryDialog(mode: _duel)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  // Paid modes open only with consent to the fair-play checks (EG-825). The
  // server refuses a paid start without it; the client asks first, so the
  // player meets a question rather than a refusal.
  testWidgets('a player who agreed enters as before', (tester) async {
    final start = _RecordingStart();

    await _pump(
      tester,
      start: start,
      consent: FakeFairPlayConsentRepository(initial: consentedFixture),
    );

    await tester.tap(find.text('Find opponent · 10'));
    await tester.pumpAndSettle();

    expect(find.text(_consent.title), findsNothing);
    expect(start.calls, 1);
  });

  testWidgets('a player who never agreed is asked before any stake moves', (
    tester,
  ) async {
    final start = _RecordingStart();

    await _pump(tester, start: start, consent: FakeFairPlayConsentRepository());

    await tester.tap(find.text('Find opponent · 10'));
    await tester.pumpAndSettle();

    expect(find.text(_consent.title), findsOneWidget);
    expect(start.calls, 0);
  });

  testWidgets('accepting records the consent and goes on into the session', (
    tester,
  ) async {
    final start = _RecordingStart();
    final consent = FakeFairPlayConsentRepository();

    await _pump(tester, start: start, consent: consent);

    await tester.tap(find.text('Find opponent · 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text(_consent.accept));
    await tester.pumpAndSettle();

    expect(consent.grants, hasLength(1));
    expect(start.calls, 1);
  });

  testWidgets('not now leaves the stake where it was', (tester) async {
    final start = _RecordingStart();

    await _pump(tester, start: start, consent: FakeFairPlayConsentRepository());

    await tester.tap(find.text('Find opponent · 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_consent.notNow));
    await tester.pumpAndSettle();

    expect(start.calls, 0);
    // Back on the entry dialog, free to try again.
    expect(find.text('Find opponent · 10'), findsOneWidget);
  });

  testWidgets('a start the server refuses for want of consent says so', (
    tester,
  ) async {
    // The pre-check let it through — the record could not be read, say — and
    // the server answered 403 "Fair-play consent required".
    final start = _RecordingStart(
      failure: DioException(
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 403),
      ),
    );

    await _pump(
      tester,
      start: start,
      consent: FakeFairPlayConsentRepository(readFailure: Exception('offline')),
    );

    await tester.tap(find.text('Find opponent · 10'));
    await tester.pumpAndSettle();

    expect(
      find.text(AppLocale.en.buildSync().puzzles.entry.consentRequired),
      findsOneWidget,
    );
  });
}
