import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/saved_toast.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Fails every save. A one-shot failure is not enough here: Riverpod retries a
/// provider that threw, so the second read would succeed and the error branch
/// would never be observed.
class _FailingSettingsRepository implements SettingsRepository {
  @override
  Future<UserSettings> get() async => _settings;

  @override
  Future<UserSettings> update(UserSettings settings) async =>
      throw Exception('offline');
}

class _StoringSettingsRepository implements SettingsRepository {
  @override
  Future<UserSettings> get() async => _settings;

  @override
  Future<UserSettings> update(UserSettings settings) async => settings;
}

const _channel = ChannelPrefs(push: true, email: false);

const _notifications = NotificationPrefs(
  yourMove: _channel,
  friendChallenges: _channel,
  friendsSocial: _channel,
  tournamentStarting: _channel,
  pairings: _channel,
  stakeSettled: _channel,
  depositsWithdrawals: _channel,
  tribunal: _channel,
);

const _settings = UserSettings(
  premove: false,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  isShownToSpectators: false,
  pieceSet: .cburnett,
  boardTheme: .brown,
  challengePolicy: .everyone,
  messagePolicy: .friends,
  onlineVisibility: .friends,
  showRatings: true,
  notifications: _notifications,
  weeklyDigest: false,
);

/// Settings are a signed-in player's: signed out, none are fetched.
const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

ProviderContainer _container(SettingsRepository repository) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _player),
      settingsRepositoryProvider.overrideWithValue(repository),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

Future<void> _pumpToast(WidgetTester tester, {required bool isError}) =>
    tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SavedToast(isVisible: true, isError: isError)),
        ),
      ),
    );

void main() {
  test('a failed autosave bumps the failure tick, not the saved one', () async {
    final container = _container(_FailingSettingsRepository());

    await container.read(userSettingsProvider.future);
    await container
        .read(userSettingsProvider.notifier)
        .save(_settings.copyWith(premove: true));

    expect(container.read(settingsSaveFailedTickProvider), 1);
    expect(container.read(settingsSavedTickProvider), 0);
  });

  test('a successful autosave leaves the failure tick alone', () async {
    final container = _container(_StoringSettingsRepository());

    await container.read(userSettingsProvider.future);
    await container
        .read(userSettingsProvider.notifier)
        .save(_settings.copyWith(premove: true));

    expect(container.read(settingsSavedTickProvider), 1);
    expect(container.read(settingsSaveFailedTickProvider), 0);
  });

  testWidgets('the toast says which outcome it is reporting', (tester) async {
    await _pumpToast(tester, isError: false);

    expect(find.text('Saved'), findsOneWidget);

    await _pumpToast(tester, isError: true);
    await tester.pump();

    expect(find.text("Couldn't save — try again"), findsOneWidget);
  });
}
