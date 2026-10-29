import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_challenge_game_use_case.dart';
import 'package:playchess2earn/src/features/create_game/presentation/dialogs/challenge_dialog.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/fake_capture.dart';

class _Harness {
  _Harness(this.container, this.devices, this.sent);

  final ProviderContainer container;
  final FakeCaptureDevices devices;

  /// Every challenge the server was asked to create, with the screen it
  /// declared.
  final List<(Game, bool?)> sent;

  CaptureGrant? get grant => container.read(captureGrantProvider);
}

/// Opens the challenge dialog the way the profile does, over a page it closes
/// back onto.
Future<_Harness> _pump(
  WidgetTester tester, {
  double availableUsd = 500,
  FakeCaptureDevices? devices,
}) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final capture = devices ?? FakeCaptureDevices();
  final sent = <(Game, bool?)>[];

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: 'challenger'),
        ),
        walletBalanceProvider.overrideWith(
          (ref) => WalletBalance(
            availableUsd: availableUsd,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
        createChallengeGameUseCaseProvider.overrideWith(
          (ref) => CreateChallengeGameUseCase(
            createGame: (game, {screenCapable}) async {
              sent.add((game, screenCapable));

              return game.copyWith(id: 'c1');
            },
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showChallengeDialog(context, nickname: 'opponent'),
                child: const Text('challenge'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  final container = ProviderScope.containerOf(
    tester.element(find.text('challenge')),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  await tester.tap(find.text('challenge'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));

  return _Harness(container, capture, sent);
}

/// Presses Send, then lets the grant, the create and the snack's slide-in
/// settle.
Future<void> _send(WidgetTester tester) async {
  await tester.ensureVisible(find.text(t.home.cg.challengeSend));
  await tester.tap(find.text(t.home.cg.challengeSend));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  final cg = t.home.cg;
  final capture = t.recording.capture;

  testWidgets('shows the real wallet balance, not the old hardcoded stub', (
    tester,
  ) async {
    await _pump(tester, availableUsd: 777);

    // The stake summary renders the balance the provider yields; the previous
    // stub always showed 10.00 regardless of the real balance.
    expect(find.text('777.00'), findsOneWidget);
    expect(find.text('10.00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a challenge offers Off and Full, Full by default at a stake', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(cg.fpOff), findsOneWidget);
    expect(find.text(cg.fpFull), findsOneWidget);
    // The note is drawn under Full alone, so it says Full is the one chosen.
    expect(find.textContaining('kept 30 days'), findsOneWidget);
  });

  testWidgets(
    'sending a Full challenge asks first and holds the grant for it',
    (tester) async {
      final app = await _pump(tester);

      await _send(tester);

      expect(app.devices.asked, const <CaptureSource>[
        .screen,
        .camera,
        .microphone,
      ]);

      expect(app.sent.single.$1.recordable, isTrue);
      expect(app.sent.single.$2, isTrue);
      expect(app.grant?.seat, const CaptureSeat.waiting('c1'));
      expect(find.text(cg.challengeSent(nickname: 'opponent')), findsOneWidget);
    },
  );

  testWidgets('a refused source sends no challenge and says which and how', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      devices: FakeCaptureDevices(isCameraGranted: false),
    );

    await _send(tester);

    expect(app.sent, isEmpty);
    expect(app.grant, isNull);
    expect(find.byType(ChallengeDialog), findsOneWidget);
    expect(
      find.text(
        '${capture.requires(sources: capture.sourceCamera)} '
        '${capture.howToAllow}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an Off challenge asks for nothing and declares nothing', (
    tester,
  ) async {
    final app = await _pump(tester);

    await tester.ensureVisible(find.text(cg.fpOff));
    await tester.tap(find.text(cg.fpOff));
    await tester.pump();
    await _send(tester);

    expect(app.devices.asked, isEmpty);
    expect(app.sent.single.$1.recordable, isFalse);
    expect(app.sent.single.$2, isNull);
    expect(app.grant, isNull);
  });
}
