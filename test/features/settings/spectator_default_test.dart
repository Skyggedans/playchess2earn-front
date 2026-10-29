import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Answers `get` with [_answer], which a test leaves unfinished to hold the
/// settings loading.
class _SettingsRepository implements SettingsRepository {
  _SettingsRepository(this._answer);

  final Future<UserSettings> _answer;

  @override
  Future<UserSettings> get() => _answer;

  @override
  Future<UserSettings> update(UserSettings settings) async => settings;
}

const _user = User(id: 1, email: 'me@test', nickname: 'winged004');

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

/// A player who turned Spectators can see me on.
const _seen = UserSettings(
  premove: false,
  autoQueen: false,
  confirmResign: true,
  moveSounds: true,
  isShownToSpectators: true,
  pieceSet: .cburnett,
  boardTheme: .brown,
  challengePolicy: .everyone,
  messagePolicy: .friends,
  onlineVisibility: .friends,
  showRatings: true,
  notifications: _notifications,
  weeklyDigest: false,
);

ProviderContainer _container({
  required User? user,
  required Future<UserSettings> settings,
}) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) async => user),
      settingsRepositoryProvider.overrideWithValue(
        _SettingsRepository(settings),
      ),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

/// The default once the signed-in user is known and every answer already in
/// hand has landed, read through a listener so the autoDispose provider lives.
Future<bool> _defaultOf(ProviderContainer container) async {
  final subscription = container.listen(
    isShownToSpectatorsByDefaultProvider,
    (_, _) {},
  );

  addTearDown(subscription.close);

  await container.read(currentUserProvider.future);
  await pumpEventQueue();

  return subscription.read();
}

void main() {
  test(
    'a guest and a player whose settings are loading are hidden from spectators',
    () async {
      final guest = _container(user: null, settings: Future.value(_seen));

      expect(await _defaultOf(guest), isFalse);

      final loading = _container(
        user: _user,
        settings: Completer<UserSettings>().future,
      );

      expect(await _defaultOf(loading), isFalse);
    },
  );

  test('a player who chose to be seen starts every game seen', () async {
    final container = _container(user: _user, settings: Future.value(_seen));

    expect(await _defaultOf(container), isTrue);
  });
}
