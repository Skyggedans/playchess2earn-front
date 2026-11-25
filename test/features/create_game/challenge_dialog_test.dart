import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_challenge_game_use_case.dart';
import 'package:playchess2earn/src/features/create_game/presentation/dialogs/challenge_dialog.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/fake_capture.dart';

Money _usdt(num amount) => Money.fromNum(amount, isoCode: 'USDT');

WalletBalance _balance(double availableUsd) =>
    WalletBalance(availableUsd: availableUsd, pendingUsd: 0, currency: 'USD');

/// What a tap on Send would do; null while it takes no taps.
GestureTapCallback? _sendTap(WidgetTester tester) => tester
    .widget<GestureDetector>(
      find
          .descendant(
            of: find.byType(GoldButton),
            matching: find.byType(GestureDetector),
          )
          .first,
    )
    .onTap;

/// The spinner a busy Send turns in place of its label.
final _sendSpinner = find.descendant(
  of: find.byType(GoldButton),
  matching: find.byType(CircularProgressIndicator),
);

class _Harness {
  _Harness(this.container, this.devices, this.sent);

  final ProviderContainer container;
  final FakeCaptureDevices devices;

  /// Every challenge the server was asked to create, with the screen it
  /// declared.
  final List<(Game, bool?)> sent;

  CaptureGrant? get grant => container.read(captureGrantProvider);
}

/// Opens the challenge dialog the way the players board does, over a page it
/// closes back onto.
Future<_Harness> _pump(
  WidgetTester tester, {
  double availableUsd = 500,
  FakeCaptureDevices? devices,
  bool isSignedIn = true,
  Future<WalletBalance> Function(Ref ref)? balance,
  bool isSettled = true,
  Object? refusal,
  bool isRealMoneyAllowed = true,
}) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final capture = devices ?? FakeCaptureDevices();
  final sent = <(Game, bool?)>[];

  final router = GoRouter(
    initialLocation: '/players',
    routes: [
      GoRoute(
        path: '/players',
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showChallengeDialog(context, nickname: 'opponent'),
              child: const Text('challenge'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, state) => Scaffold(
          body: Text('sign-in from ${state.uri.queryParameters['from']}'),
        ),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      // A failed balance read is answered by the dialog, not by a retry timer
      // that would outlive the test.
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async =>
              isSignedIn ? const User(id: 7, nickname: 'challenger') : null,
        ),
        walletBalanceProvider.overrideWith(
          balance ?? (ref) async => _balance(availableUsd),
        ),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
        isRealMoneyAllowedProvider.overrideWithValue(isRealMoneyAllowed),
        createChallengeGameUseCaseProvider.overrideWith(
          (ref) => CreateChallengeGameUseCase(
            createGame: (game, {screenCapable}) async {
              if (refusal != null) throw refusal;

              sent.add((game, screenCapable));

              return game.copyWith(id: 'c1');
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

  if (isSettled) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }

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

/// Taps [option] in the fair-play section.
Future<void> _choose(WidgetTester tester, String option) async {
  final finder = find.descendant(
    of: find.byType(FairPlaySection),
    matching: find.text(option),
  );

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

/// Leaves [text] in the stake field, which reports the amount on every edit.
Future<void> _typeStake(WidgetTester tester, String text) async {
  final field = find.descendant(
    of: find.byType(BalanceAndStakeSection),
    matching: find.byType(TextField),
  );

  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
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

  /// Free play only — a region that allows no stakes, or the Telegram Mini
  /// App (EG-849): the challenge opens at no stake, offers no stake field and
  /// no way to add funds, and goes out free, as the lobby form already does.
  testWidgets(
    'where real money is off, a challenge is free and asks no stake',
    (tester) async {
      final harness = await _pump(tester, isRealMoneyAllowed: false);

      expect(
        find.descendant(
          of: find.byType(BalanceAndStakeSection),
          matching: find.byType(TextField),
        ),
        findsNothing,
      );
      expect(find.text(t.lobby.balanceCard.addFunds), findsNothing);

      await _choose(tester, cg.fpOff);
      await _send(tester);

      expect(harness.sent, hasLength(1));
      expect(harness.sent.single.$1.bet.isZero, isTrue);
    },
  );

  testWidgets('a challenge offers Off and Full, Full by default at a stake', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(cg.fpOff), findsOneWidget);
    expect(find.text(cg.fpFull), findsOneWidget);
    // The note is drawn under Full alone, so it says Full is the one chosen.
    expect(find.textContaining('kept 30 days'), findsOneWidget);
  });

  // A stake taken to zero and set again crosses zero twice. Fair play may
  // follow the stake only until the challenger taps Off or Full; after that
  // the choice is theirs, whatever the stake does.
  testWidgets(
    'an Off chosen at a stake survives the stake taken to zero and set again',
    (tester) async {
      final app = await _pump(tester);

      await _choose(tester, cg.fpOff);
      await _typeStake(tester, '0');
      await _typeStake(tester, '5');
      await _send(tester);

      expect(app.devices.asked, isEmpty);
      expect(app.sent.single.$1.bet, _usdt(5));
      expect(app.sent.single.$1.recordable, isFalse);
    },
  );

  testWidgets(
    'a Full chosen on a free challenge survives a stake set and taken back to zero',
    (tester) async {
      final app = await _pump(tester);

      await _typeStake(tester, '0');
      await _choose(tester, cg.fpFull);
      await _typeStake(tester, '5');
      await _typeStake(tester, '0');
      await _send(tester);

      expect(app.devices.asked, hasLength(3));
      expect(app.sent.single.$1.bet.isZero, isTrue);
      expect(app.sent.single.$1.recordable, isTrue);
    },
  );

  testWidgets('an untapped challenge follows its stake', (tester) async {
    // Nobody has chosen yet, so the stake leads: taken to zero the challenge
    // is Off, set again it is Full.
    final app = await _pump(tester);

    await _typeStake(tester, '0');
    await _typeStake(tester, '5');
    await _send(tester);

    expect(app.sent.single.$1.bet, _usdt(5));
    expect(app.sent.single.$1.recordable, isTrue);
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

  // A second seat does not share a request still in the browser's prompts: it
  // is refused as a table already held. Send must turn busy in its press, or
  // an impatient double press tells the challenger they hold a recorded game.
  testWidgets(
    'a second press on Send while the picker is open asks once and sends once',
    (tester) async {
      final gate = Completer<void>();
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(screenGate: gate),
      );

      final send = find.byType(GoldButton);

      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pump();

      expect(find.text(cg.challengeSending), findsOneWidget);

      await tester.tap(send, warnIfMissed: false);
      await tester.pump();

      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(app.devices.asked, hasLength(3));
      expect(app.sent, hasLength(1));
      // The second press is not a second table: it is not refused as one.
      expect(find.text(capture.fullTableHeld), findsNothing);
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

  // A guest reaches this dialog from the players board and from a public
  // profile. With no balance only a free challenge can be sent, and Full is
  // still theirs to pick: the press must send them to sign-in before the
  // browser is asked for anything, not prompt and then fail unsigned.
  testWidgets(
    'a guest sending a free Full challenge is sent to sign-in without a prompt',
    (tester) async {
      final app = await _pump(tester, isSignedIn: false, availableUsd: 0);

      await tester.enterText(
        find.descendant(
          of: find.byType(BalanceAndStakeSection),
          matching: find.byType(TextField),
        ),
        '0',
      );
      await tester.pump();
      await tester.ensureVisible(find.text(cg.fpFull));
      await tester.tap(find.text(cg.fpFull));
      await tester.pump();

      expect(find.textContaining('kept 30 days'), findsOneWidget);

      await tester.ensureVisible(find.text(cg.challengeSend));
      await tester.tap(find.text(cg.challengeSend));
      await tester.pumpAndSettle();

      expect(find.text('sign-in from /players'), findsOneWidget);
      expect(find.byType(ChallengeDialog), findsNothing);
      expect(app.devices.asked, isEmpty);
      expect(app.sent, isEmpty);
      expect(app.grant, isNull);
    },
  );

  // EG-771: a balance on its way was read as zero, so every staked challenge
  // was judged short and Send stayed dead until the wallet answered.
  testWidgets(
    'a staked challenge whose balance is still on its way waits on a small '
    'spinner, not a shortfall',
    (tester) async {
      final pending = Completer<WalletBalance>();

      await _pump(tester, balance: (ref) => pending.future, isSettled: false);

      expect(_sendSpinner, findsOneWidget);

      final size = tester.getSize(_sendSpinner);

      expect(size.width, size.height);
      expect(size.width, lessThanOrEqualTo(24));
      expect(_sendTap(tester), isNull);
      expect(find.text('0.00'), findsNothing);

      pending.complete(_balance(500));
      await tester.pump();
      await tester.pump();

      expect(_sendSpinner, findsNothing);
      expect(_sendTap(tester), isNotNull);
      expect(find.text('500.00'), findsOneWidget);
    },
  );

  testWidgets('a slow balance that turns out short still holds Send', (
    tester,
  ) async {
    final pending = Completer<WalletBalance>();

    await _pump(tester, balance: (ref) => pending.future, isSettled: false);

    pending.complete(_balance(1));
    await tester.pump();
    await tester.pump();

    expect(_sendSpinner, findsNothing);
    expect(_sendTap(tester), isNull);
  });

  testWidgets('a free challenge never waits on the balance', (tester) async {
    final pending = Completer<WalletBalance>();

    final app = await _pump(
      tester,
      balance: (ref) => pending.future,
      isSettled: false,
    );

    await _typeStake(tester, '0');

    expect(_sendSpinner, findsNothing);
    expect(_sendTap(tester), isNotNull);

    await _send(tester);

    expect(app.sent.single.$1.bet.isZero, isTrue);
  });

  testWidgets(
    'a balance that could not be read says so with Try again and judges no '
    'shortfall',
    (tester) async {
      await _pump(
        tester,
        balance: (ref) async => throw Exception('offline'),
        isSettled: false,
      );
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.text(cg.challengeBalanceFailed), findsOneWidget);
      expect(find.text(cg.challengeBalanceRetry), findsOneWidget);
      expect(_sendSpinner, findsNothing);
      expect(_sendTap(tester), isNull);
    },
  );

  testWidgets('Try again reads the balance again and frees Send', (
    tester,
  ) async {
    var calls = 0;
    var isOffline = true;

    await _pump(
      tester,
      balance: (ref) async {
        calls++;

        if (isOffline) throw Exception('offline');

        return _balance(500);
      },
      isSettled: false,
    );
    await tester.pump(const Duration(milliseconds: 16));

    expect(calls, 1);

    isOffline = false;
    await tester.ensureVisible(find.text(cg.challengeBalanceRetry));
    await tester.tap(find.text(cg.challengeBalanceRetry));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();

    expect(calls, 2);
    expect(find.text(cg.challengeBalanceFailed), findsNothing);
    expect(_sendTap(tester), isNotNull);
  });

  group('a second challenge to the same player (EG-800)', () {
    DioException refusal(Map<String, dynamic> body) => DioException(
      requestOptions: RequestOptions(path: '/lobby'),
      response: Response(
        requestOptions: RequestOptions(path: '/lobby'),
        statusCode: 400,
        data: body,
      ),
    );

    testWidgets('names the player the challenge is already waiting for', (
      tester,
    ) async {
      await _pump(
        tester,
        refusal: refusal({
          'code': 400,
          'message': 'Challenge is already created',
          'error': 'CHALLENGE_ALREADY_SENT',
        }),
      );

      await _send(tester);

      expect(
        find.text(cg.challengeAlreadyWaiting(nickname: 'opponent')),
        findsOneWidget,
      );
      expect(find.text(cg.challengeError), findsNothing);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('is recognised from a server that sends no code yet', (
      tester,
    ) async {
      await _pump(
        tester,
        refusal: refusal({
          'code': 400,
          'message': 'Challenge is already created',
        }),
      );

      await _send(tester);

      expect(
        find.text(cg.challengeAlreadyWaiting(nickname: 'opponent')),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('any other refusal keeps the general message', (tester) async {
      await _pump(
        tester,
        refusal: refusal({'code': 400, 'message': 'Something else'}),
      );

      await _send(tester);

      expect(find.text(cg.challengeError), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
    });
  });
}
