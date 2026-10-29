import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_public_game_use_case.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// Start the battle and Find an opponent on a Full table ask for the screen,
/// the camera and the microphone in the click — the screen picker needs the
/// click's user activation — and a source refused makes no call at all.
class _Harness {
  _Harness(this.container, this.devices, this.created);

  final ProviderContainer container;
  final FakeCaptureDevices devices;

  /// Every game the server was asked to create, with the screen it declared.
  final List<(Game, bool?)> created;

  CaptureGrant? get grant => container.read(captureGrantProvider);
}

Game _draft({required bool isRecordable}) => Game.defaults().copyWith(
  bet: Money.fromNum(5, isoCode: 'USDT'),
  recordable: isRecordable,
);

Future<_Harness> _pump(
  WidgetTester tester, {
  bool isRecordable = true,
  FakeCaptureDevices? devices,
  Object? failure,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final capture = devices ?? FakeCaptureDevices();
  final created = <(Game, bool?)>[];

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: .min,
              children: [
                const Text('the lobby'),
                StartGameSection(
                  game: _draft(isRecordable: isRecordable),
                  balance: 500,
                  onAddFunds: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: Text('the search')),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, _) => const Scaffold(body: Text('sign-in')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: 'winged004'),
        ),
        isRealMoneyAllowedProvider.overrideWithValue(true),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
        createPublicGameUseCaseProvider.overrideWith(
          (ref) => CreatePublicGameUseCase(
            createGame: (game, {screenCapable}) async {
              created.add((game, screenCapable));

              if (failure != null) throw failure;

              return game.copyWith(id: 'g7', position: 5);
            },
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(StartGameSection)),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  return _Harness(container, capture, created);
}

/// Presses Start, then lets the grant, the create and the snack's slide-in
/// settle.
Future<void> _start(WidgetTester tester) async {
  await tester.tap(find.byType(GoldButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

/// The sentence a refusal of [sources] is said in.
String _requires(String sources) {
  final capture = t.recording.capture;

  return '${capture.requires(sources: sources)} ${capture.howToAllow}';
}

void main() {
  final capture = t.recording.capture;

  testWidgets('Start on a Full draft asks first and declares the screen', (
    tester,
  ) async {
    final app = await _pump(tester);

    await _start(tester);

    expect(app.devices.asked, const <CaptureSource>[
      .screen,
      .camera,
      .microphone,
    ]);

    expect(app.created.single.$2, isTrue);
    expect(app.grant?.seat, const CaptureSeat.waiting('g7'));
    expect(find.text(t.home.cg.createdAt(pos: 5)), findsOneWidget);
  });

  testWidgets(
    'a refused source keeps the form, makes no game and says which and how',
    (tester) async {
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await _start(tester);

      expect(app.created, isEmpty);
      expect(app.grant, isNull);
      expect(find.text(_requires(capture.sourceCamera)), findsOneWidget);
      expect(find.text(t.home.cg.start), findsOneWidget);
    },
  );

  testWidgets('a tab or a window is refused in its own words', (tester) async {
    final app = await _pump(
      tester,
      devices: FakeCaptureDevices(screen: .tabOrWindow),
    );

    await _start(tester);

    expect(app.created, isEmpty);
    expect(find.text(capture.wholeScreenOnly), findsOneWidget);
  });

  testWidgets('Start on an Off draft asks for nothing and declares nothing', (
    tester,
  ) async {
    final app = await _pump(tester, isRecordable: false);

    await _start(tester);

    expect(app.devices.asked, isEmpty);
    expect(app.created, hasLength(1));
    expect(app.created.single.$2, isNull);
    expect(app.grant, isNull);
  });

  testWidgets(
    'FULL_TABLE_HELD from the server is said in its own words and the grant let go',
    (tester) async {
      final app = await _pump(tester, failure: fullTableHeldError());

      await _start(tester);

      expect(find.text(capture.fullTableHeld), findsOneWidget);
      expect(app.grant, isNull);
      expect(app.devices.opened.values, hasLength(3));
      expect(app.devices.opened.values.every(app.devices.isStopped), isTrue);
    },
  );

  testWidgets(
    'a second press while the picker is open asks once and creates once',
    (tester) async {
      final gate = Completer<void>();
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(screenGate: gate),
      );

      await tester.tap(find.byType(GoldButton));
      await tester.pump();
      await tester.tap(find.byType(GoldButton), warnIfMissed: false);
      await tester.pump();

      expect(find.text(t.home.cg.creating), findsOneWidget);

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(app.created, hasLength(1));
      // The second press is not a second table: it is not refused as one.
      expect(find.text(capture.fullTableHeld), findsNothing);
    },
  );

  testWidgets(
    'Find an opponent on a Full draft asks in the click, then goes to the search',
    (tester) async {
      final app = await _pump(tester);

      await tester.tap(find.text(t.matchmaking.entry.quickPair));
      await tester.pumpAndSettle();

      expect(find.text('the search'), findsOneWidget);
      expect(app.devices.asked, hasLength(3));
      expect(app.grant?.seat, const CaptureSeat.pending());
      expect(app.created, isEmpty);
    },
  );

  testWidgets('Find an opponent refused stays on the form and says why', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      devices: FakeCaptureDevices(isMicrophoneGranted: false),
    );

    await tester.tap(find.text(t.matchmaking.entry.quickPair));
    await tester.pumpAndSettle();

    expect(find.text('the lobby'), findsOneWidget);
    expect(find.text('the search'), findsNothing);
    expect(find.text(_requires(capture.sourceMicrophone)), findsOneWidget);
    expect(app.grant, isNull);
  });
}
