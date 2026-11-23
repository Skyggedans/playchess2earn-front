import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/game_layout_setting.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/game_sound_setting.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stubs only the repository boundary. `UpdateUserSettingsUseCase` and the real
/// `UserSettingsNotifier` both still run, so a field dropped anywhere between
/// the widget and the wire shows up in [saved] just as surely as one dropped in
/// the toggle's `copyWith`.
class _RecordingSettingsRepository implements SettingsRepository {
  _RecordingSettingsRepository(this._stored);

  final UserSettings _stored;
  final List<UserSettings> saved = [];

  @override
  Future<UserSettings> get() async => _stored;

  @override
  Future<UserSettings> update(UserSettings settings) async {
    saved.add(settings);

    return settings;
  }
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

const _stored = UserSettings(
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

Future<_RecordingSettingsRepository> _pump(WidgetTester tester) async {
  final repo = _RecordingSettingsRepository(_stored);

  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _player),
        settingsRepositoryProvider.overrideWithValue(repo),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: GameSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repo;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Settings → Game offers no record-by-default toggles', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Record camera by default'), findsNothing);
    expect(find.text('Record screen by default'), findsNothing);
  });

  testWidgets('flipping a toggle saves the whole settings', (tester) async {
    final repo = await _pump(tester);

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.saved, hasLength(1));
    expect(repo.saved.single.premove, isTrue);
    // The PUT replaces the whole row: every other field goes out as stored.
    expect(repo.saved.single, _stored.copyWith(premove: true));
  });

  testWidgets('Spectators can see me is saved on its own', (tester) async {
    final repo = await _pump(tester);

    expect(find.text('Spectators can see me'), findsOneWidget);

    // Section order: premove, autoQueen, confirmResign, then Spectators can
    // see me where the two record-by-default toggles were. Sounds sits
    // between them with a set to pick rather than a switch.
    await tester.tap(find.byType(SettingsToggle).at(3));
    await tester.pumpAndSettle();

    expect(repo.saved.single.isShownToSpectators, isTrue);
    expect(repo.saved.single.premove, _stored.premove);
    expect(repo.saved.single, _stored.copyWith(isShownToSpectators: true));
  });

  testWidgets('the game screen layout is chosen here too', (tester) async {
    await _pump(tester);

    expect(find.byType(GameLayoutSetting), findsOneWidget);
  });

  testWidgets('the sounds are chosen here, no longer a row saying none', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(GameSoundSetting), findsOneWidget);
    expect(find.text('The board makes no sound yet.'), findsNothing);
  });
}
