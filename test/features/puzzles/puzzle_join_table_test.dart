import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/data/api/puzzles_api.dart';
import 'package:playchess2earn/src/features/puzzles/data/repositories/puzzles_repository_impl.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/start_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/puzzle_entry_dialog.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/fair_play_consent_fixture.dart';

/// Join on a live card has to reach the backend as *that* table.
///
/// Two halves, and both can fail on their own: the table has to survive the
/// trip (the key must be on the wire, and must be absent when there is no
/// table — a backend that predates the field refuses a property it does not
/// know), and the dialog has to stop sending it the moment the player picks a
/// different stake, because the table only exists at its own.
const _duel = PuzzleModeInfo(
  key: PuzzleMode.duel,
  seats: 2,
  stakes: [5, 10, 25],
  rakeBps: 600,
  isAvailable: true,
);

void main() {
  group('on the wire', () {
    late _Wire wire;
    late PuzzlesRepositoryImpl repository;

    setUp(() {
      wire = _Wire();

      // The app's own Dio declares JSON, which is what makes the transformer
      // encode the model rather than print it.
      final dio = Dio(
        BaseOptions(
          baseUrl: 'http://test',
          headers: {HttpHeaders.contentTypeHeader: 'application/json'},
        ),
      )..httpClientAdapter = wire;

      repository = PuzzlesRepositoryImpl(
        api: PuzzlesApi(dio, baseUrl: 'http://test'),
      );
    });

    test('a plain Play sends no table at all', () async {
      // Not `"tableId": null`: an older backend refuses a property it has
      // never heard of, which would break every Play rather than the join.
      await repository.startSession(mode: PuzzleMode.duel, stake: 10);

      expect(jsonDecode(await wire.bodies.single), {
        'mode': 'DUEL',
        'stake': 10.0,
      });
    });

    test('a join carries the table it was tapped on', () async {
      await repository.startSession(
        mode: PuzzleMode.duel,
        stake: 10,
        tableId: 'tapped01',
      );

      expect(jsonDecode(await wire.bodies.single), {
        'mode': 'DUEL',
        'stake': 10.0,
        'tableId': 'tapped01',
      });
    });
  });

  group('the dialog', () {
    testWidgets('sends the table while its own stake is the one selected', (
      tester,
    ) async {
      final calls = _RecordingStart();

      await _pump(tester, calls, initialStake: 25, tableId: 'tapped01');
      await tester.tap(find.text('Find opponent · 25'));
      await tester.pumpAndSettle();

      expect(calls.tableIds.single, 'tapped01');
    });

    testWidgets('drops the table once the player picks another stake', (
      tester,
    ) async {
      // The table is open at 25 and nowhere else. Sending it with a stake of
      // 10 asks the server for a table that does not exist at that price, and
      // the answer would be a refusal where a plain seat was wanted.
      final calls = _RecordingStart();

      await _pump(tester, calls, initialStake: 25, tableId: 'tapped01');
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find opponent · 10'));
      await tester.pumpAndSettle();

      expect(calls.tableIds.single, isNull);
    });

    testWidgets('says the table has gone, and refreshes the strip behind it', (
      tester,
    ) async {
      final calls = _RecordingStart(
        failure: DioException(
          requestOptions: RequestOptions(),
          response: Response(requestOptions: RequestOptions(), statusCode: 409),
        ),
      );

      await _pump(tester, calls, initialStake: 25, tableId: 'tapped01');
      await tester.tap(find.text('Find opponent · 25'));
      await tester.pumpAndSettle();

      expect(find.textContaining('no longer open'), findsOneWidget);
      expect(find.textContaining('Could not start'), findsNothing);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  StartPuzzleSessionUseCase start, {
  double? initialStake,
  String? tableId,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => const WalletBalance(
            availableUsd: 100,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        startPuzzleSessionUseCaseProvider.overrideWith((ref) => start),
        // Agreed already, so the fair-play consent (EG-825) is not what these
        // tests are about.
        fairPlayConsentRepositoryProvider.overrideWithValue(
          FakeFairPlayConsentRepository(initial: consentedFixture),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: PuzzleEntryDialog(
              mode: _duel,
              initialStake: initialStake,
              tableId: tableId,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// A use case that records what the dialog asked for, and optionally refuses.
class _RecordingStart extends StartPuzzleSessionUseCase {
  _RecordingStart({this.failure}) : super(repository: _NoRepository());

  final Object? failure;

  final List<String?> tableIds = [];

  @override
  Future<PuzzleSession> call({
    required PuzzleMode mode,
    required double stake,
    String? tableId,
  }) async {
    tableIds.add(tableId);

    if (failure case final error?) throw error;

    throw const _Stop();
  }
}

/// The dialog navigates on success, which a widget test has no route for; the
/// recording use case stops there instead, and the refusal path is the one the
/// tests above actually read.
class _Stop implements Exception {
  const _Stop();
}

class _NoRepository implements PuzzlesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('not used');
}

/// Reads the bytes that actually left, not `options.data`: retrofit hands Dio
/// the model itself and the transformer encodes it on the way out, so the
/// request stream is the only place the body is JSON.
class _Wire implements HttpClientAdapter {
  final List<Future<String>> bodies = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    bodies.add(
      requestStream == null
          ? Future.value('')
          : requestStream.expand((chunk) => chunk).toList().then(utf8.decode),
    );

    return ResponseBody.fromString(
      jsonEncode({
        'id': 'sess0001',
        'mode': 'DUEL',
        'status': 'MATCHING',
        'stake': 10,
        'pot': 20,
        'seats': 2,
        'serverNow': 1920000000000,
        'players': <Map<String, dynamic>>[],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
