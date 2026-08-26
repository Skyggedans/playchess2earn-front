import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/probe_media_devices_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.infoBar;

class _StubProbe implements ProbeMediaDevicesUseCase {
  const _StubProbe({this.isGranted = true});

  final bool isGranted;

  @override
  Future<CameraProbe> camera() async => (isGranted: isGranted, track: null);

  @override
  Future<MicrophoneProbe> microphone() async =>
      (isGranted: isGranted, track: null);
}

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<IList<Spectator>> build(String gameId) =>
      Stream.value(const IListConst([]));
}

GameState _waitingGame({GameSide ownSide = GameSide.white}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: ownSide,
  currentSide: .white,
  whitePlayerTime: const Duration(minutes: 30),
  blackPlayerTime: const Duration(minutes: 30),
  status: .waitingForOpponent,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    id: _gameId,
    timeLimit: .limited,
    recordable: false,
    bet: Money.fromNum(10, isoCode: 'USDT'),
    whitePlayer: ownSide == .white
        ? const User(id: 1, nickname: 'you', rating: 1163)
        : null,
    blackPlayer: ownSide == .black
        ? const User(id: 1, nickname: 'you', rating: 1163)
        : null,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  GameSide ownSide = GameSide.white,
  ProbeMediaDevicesUseCase probe = const _StubProbe(),
  double width = 1440,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(_waitingGame(ownSide: ownSide)),
        ),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed()),
        probeMediaDevicesUseCaseProvider.overrideWithValue(probe),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: InfoBarBlock(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  // The tag used to be a constant green ✓ READY drawn whenever the phase was
  // "waiting", pinned to the White seat.
  testWidgets('a ready camera earns the READY tag', (tester) async {
    await _pump(tester);

    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
  });

  testWidgets('a refused camera is not called ready', (tester) async {
    await _pump(tester, probe: const _StubProbe(isGranted: false));

    expect(find.text(_l10n.ready.toUpperCase()), findsNothing);
    expect(find.text(_l10n.noCamera.toUpperCase()), findsOneWidget);
  });

  testWidgets('a creator who took black gets the tag on their own seat', (
    tester,
  ) async {
    // It was hardcoded to White, so this drew "ready" on the empty seat
    // opposite the only player at the table.
    await _pump(tester, ownSide: .black);

    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
  });

  // The compact row puts a rating chip and a status word beside each other in
  // half a phone's width; the wide bar already scales its tag down.
  testWidgets('a phone-width bar scales the tag rather than overflowing', (
    tester,
  ) async {
    const phoneWidth = 390.0;

    await _pump(tester, width: phoneWidth);

    // The tag itself must not be what breaks the row: it scales down inside a
    // FittedBox, so it never asks the row for more than the seat can give.
    final tag = find.ancestor(
      of: find.text(_l10n.ready.toUpperCase()),
      matching: find.byType(FittedBox),
    );

    expect(tag, findsWidgets);
    expect(tester.getSize(tag.first).width, lessThan(phoneWidth / 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the seat with a player in it carries a tag', (
    tester,
  ) async {
    await _pump(tester);

    // The other seat is still empty; it gets the waiting placeholder, not a
    // verdict about devices nothing here can see.
    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
    expect(find.text(_l10n.checkingCamera.toUpperCase()), findsNothing);
  });
}
