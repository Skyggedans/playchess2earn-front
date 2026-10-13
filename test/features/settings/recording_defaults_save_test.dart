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
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stubs only the repository boundary. `UpdateUserSettingsUseCase` and the real
/// `UserSettingsNotifier` both still run, so a field dropped anywhere between
/// the widget and the wire shows up in [saved] just as surely as one dropped in
/// the toggle's `copyWith`.
class _RecordingSettingsRepository implements SettingsRepository {
  _RecordingSettingsRepository(this._stored);

  final UserSettings _stored;
  final List<UserSettings> saved = [];

  /// Set before a save to make that one save throw instead of recording.
  Object? failNext;

  @override
  Future<UserSettings> get() async => _stored;

  @override
  Future<UserSettings> update(UserSettings settings) async {
    final failure = failNext;

    if (failure != null) {
      failNext = null;

      throw failure;
    }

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

/// A player who consented to both recordings during onboarding — the state the
/// full-replace PUT used to wipe.
const _consented = UserSettings(
  premove: false,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  recordCameraDefault: true,
  recordScreenDefault: true,
  pieceSet: .cburnett,
  boardTheme: .brown,
  challengePolicy: .everyone,
  messagePolicy: .friends,
  onlineVisibility: .friends,
  showRatings: true,
  notifications: _notifications,
  weeklyDigest: false,
);

Future<_RecordingSettingsRepository> _pump(WidgetTester tester) async {
  final repo = _RecordingSettingsRepository(_consented);

  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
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
  testWidgets('flipping an unrelated toggle keeps the recording consent', (
    tester,
  ) async {
    final repo = await _pump(tester);

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.saved, hasLength(1));
    expect(repo.saved.single.premove, isTrue);
    expect(repo.saved.single.recordCameraDefault, isTrue);
    expect(repo.saved.single.recordScreenDefault, isTrue);
  });

  testWidgets('the recording toggles are rendered and save their own field', (
    tester,
  ) async {
    final repo = await _pump(tester);

    expect(find.text('Record camera by default'), findsOneWidget);
    expect(find.text('Record screen by default'), findsOneWidget);

    // Section order: premove, autoQueen, confirmResign, moveSounds, then the
    // two recording defaults.
    await tester.tap(find.byType(SettingsToggle).at(4));
    await tester.pumpAndSettle();

    expect(repo.saved.single.recordCameraDefault, isFalse);
    expect(repo.saved.single.recordScreenDefault, isTrue);
  });

  testWidgets('the game screen layout is chosen here too', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await _pump(tester);

    expect(find.byType(GameLayoutSetting), findsOneWidget);
  });
}
