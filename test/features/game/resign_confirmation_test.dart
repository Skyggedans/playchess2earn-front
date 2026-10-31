import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/settings_fixture.dart';

const _gameId = 'g1';
final _confirmationL10n = AppLocale.en.buildSync().game.gameControls;
final _commonL10n = AppLocale.en.buildSync().common;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSettingsRepository implements SettingsRepository {
  _StubSettingsRepository(this._stored);

  final UserSettings _stored;

  @override
  Future<UserSettings> get() async => _stored;

  @override
  Future<UserSettings> update(UserSettings settings) async => settings;
}

/// A repository that never answers: the settings are still in flight.
class _PendingSettingsRepository implements SettingsRepository {
  @override
  Future<UserSettings> get() => Completer<UserSettings>().future;

  @override
  Future<UserSettings> update(UserSettings settings) async => settings;
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  int resignCalls = 0;
  int offerDrawCalls = 0;

  @override
  void resign({int? round}) => resignCalls++;

  @override
  void offerDraw({int? round}) => offerDrawCalls++;
}

final _gameState = GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: .inProgress,
  ownSide: .white,
  isSpectator: false,
  fullMoves: 4,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(seconds: 300),
  blackPlayerTime: const Duration(seconds: 200),
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.parse('10', isoCode: 'USDT'),
  ),
);

/// Pumps the icon row with the player's settings behind it.
///
/// [isConfirmed] is "Confirm resign & draw offers"; a null [isConfirmed]
/// leaves the settings fetch unanswered, which is the state the controls are
/// in for the first moments of every game.
Future<_RecordingCommands> _pump(
  WidgetTester tester, {
  required bool? isConfirmed,
}) async {
  final commands = _RecordingCommands();

  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(_gameState)),
        gameCommandsUseCaseProvider(_gameId).overrideWith(
          (ref) => GameCommandsUseCase(gameCommandRepository: commands),
        ),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'you', rating: 1500),
        ),
        settingsRepositoryProvider.overrideWithValue(
          isConfirmed == null
              ? _PendingSettingsRepository()
              : _StubSettingsRepository(
                  userSettingsFixture.copyWith(confirmResign: isConfirmed),
                ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: GameControls(gameId: _gameId)),
        ),
      ),
    ),
  );

  final container = ProviderScope.containerOf(
    tester.element(find.byType(GameControls)),
  );

  if (isConfirmed != null) {
    await container.read(userSettingsProvider.future);
  }

  await tester.pump();
  await tester.pump();

  return commands;
}

void main() {
  group('with "Confirm resign & draw offers" on', () {
    testWidgets('the flag asks before it resigns', (tester) async {
      final commands = await _pump(tester, isConfirmed: true);

      await tester.tap(find.byKey(E2eKeys.gameResign));
      await tester.pump();

      expect(find.text(_confirmationL10n.resign), findsOneWidget);
      expect(commands.resignCalls, 0);

      await tester.tap(find.byKey(E2eKeys.gameResignConfirm));
      await tester.pump();

      expect(commands.resignCalls, 1);
    });

    testWidgets('the draw offer asks before it goes out', (tester) async {
      final commands = await _pump(tester, isConfirmed: true);

      await tester.tap(find.byKey(E2eKeys.gameOfferDraw));
      await tester.pump();

      expect(find.text(_confirmationL10n.offerDraw), findsOneWidget);
      expect(commands.offerDrawCalls, 0);

      await tester.tap(find.byKey(E2eKeys.gameOfferDrawConfirm));
      await tester.pump();

      expect(commands.offerDrawCalls, 1);
    });

    testWidgets('Cancel sends neither', (tester) async {
      final commands = await _pump(tester, isConfirmed: true);

      await tester.tap(find.byKey(E2eKeys.gameResign));
      await tester.pump();
      await tester.tap(find.text(_commonL10n.cancel));
      await tester.pump();

      expect(commands.resignCalls, 0);
      expect(find.byKey(E2eKeys.gameResign), findsOneWidget);
    });
  });

  group('with "Confirm resign & draw offers" off', () {
    testWidgets('the flag resigns on the one tap', (tester) async {
      final commands = await _pump(tester, isConfirmed: false);

      await tester.tap(find.byKey(E2eKeys.gameResign));
      await tester.pump();

      expect(commands.resignCalls, 1);
      expect(find.text(_confirmationL10n.resign), findsNothing);
      expect(find.byKey(E2eKeys.gameResignConfirm), findsNothing);
    });

    testWidgets('the draw offer goes straight out', (tester) async {
      final commands = await _pump(tester, isConfirmed: false);

      await tester.tap(find.byKey(E2eKeys.gameOfferDraw));
      await tester.pump();

      expect(commands.offerDrawCalls, 1);
      expect(find.byKey(E2eKeys.gameOfferDrawConfirm), findsNothing);
    });
  });

  // The guard is what the default is for: a tap that lands before the row
  // arrives — or while the account has no row at all — must not throw a
  // staked game away because the answer was late.
  testWidgets('an unanswered settings fetch still asks', (tester) async {
    final commands = await _pump(tester, isConfirmed: null);

    await tester.tap(find.byKey(E2eKeys.gameResign));
    await tester.pump();

    expect(find.text(_confirmationL10n.resign), findsOneWidget);
    expect(commands.resignCalls, 0);
  });
}
