import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/settings/integration/settings_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Answers `get` with [answer], which a test leaves unfinished to hold the
/// settings loading and swaps when the stored row changes, counts every fetch
/// and records every save.
class _SettingsRepository implements SettingsRepository {
  _SettingsRepository(this.answer);

  Future<UserSettings> answer;

  int fetchCount = 0;

  final List<UserSettings> saved = [];

  @override
  Future<UserSettings> get() {
    fetchCount++;

    return answer;
  }

  @override
  Future<UserSettings> update(UserSettings settings) async {
    saved.add(settings);

    return settings;
  }
}

const _user = User(id: 1, email: 'me@test', nickname: 'winged004');

/// Whoever signs in on the same tab after [_user] signs out.
const _nextUser = User(id: 2, email: 'next@test', nickname: 'rook_lift');

/// Who is signed in, switchable mid-test the way a sign-out and the next
/// sign-in switch it on the web, where the page does not reload.
class _Session extends Notifier<User?> {
  @override
  User? build() => null;

  void switchTo(User? user) => state = user;
}

final _sessionProvider = NotifierProvider<_Session, User?>(_Session.new);

/// The onboarding's write of the switch, made from a provider's ref the way
/// the onboarding controller makes it.
final _saveShownProvider = FutureProvider<void>(
  (ref) => saveShownToSpectators(ref, isShown: true),
);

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

/// A player who left it off, and whose every other choice differs from
/// [_seen]'s, so a save made from the wrong row shows in any field.
const _hidden = UserSettings(
  premove: true,
  autoQueen: true,
  confirmResign: false,
  moveSounds: false,
  isShownToSpectators: false,
  pieceSet: .merida,
  boardTheme: .blue,
  challengePolicy: .friends,
  messagePolicy: .everyone,
  onlineVisibility: .everyone,
  showRatings: false,
  notifications: NotificationPrefs(
    yourMove: ChannelPrefs(push: false, email: true),
    friendChallenges: _channel,
    friendsSocial: _channel,
    tournamentStarting: _channel,
    pairings: _channel,
    stakeSettled: _channel,
    depositsWithdrawals: _channel,
    tribunal: _channel,
  ),
  weeklyDigest: true,
);

ProviderContainer _container({
  required User? user,
  required _SettingsRepository settings,
}) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith(
        (ref) async => ref.watch(_sessionProvider),
      ),
      settingsRepositoryProvider.overrideWithValue(settings),
    ],
  );

  addTearDown(container.dispose);
  _switchTo(container, user);

  return container;
}

void _switchTo(ProviderContainer container, User? user) =>
    container.read(_sessionProvider.notifier).switchTo(user);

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

/// [_user] signs out and [_nextUser] signs in on the same tab, the stored
/// settings now being [next]'s answer.
Future<void> _signInNext(
  ProviderContainer container,
  _SettingsRepository settings, {
  required Future<UserSettings> next,
}) async {
  settings.answer = next;
  _switchTo(container, null);
  await container.read(currentUserProvider.future);
  await pumpEventQueue();
  _switchTo(container, _nextUser);
  await container.read(currentUserProvider.future);
}

void main() {
  test(
    'a guest and a player whose settings are loading are hidden from spectators',
    () async {
      final guest = _container(
        user: null,
        settings: _SettingsRepository(Future.value(_seen)),
      );

      expect(await _defaultOf(guest), isFalse);

      final loading = _container(
        user: _user,
        settings: _SettingsRepository(Completer<UserSettings>().future),
      );

      expect(await _defaultOf(loading), isFalse);
    },
  );

  test('a player who chose to be seen starts every game seen', () async {
    final container = _container(
      user: _user,
      settings: _SettingsRepository(Future.value(_seen)),
    );

    expect(await _defaultOf(container), isTrue);
  });

  test('the next player to sign in on the same tab is hidden while their own '
      'settings load, whatever the last player chose', () async {
    final settings = _SettingsRepository(Future.value(_seen));
    final container = _container(user: _user, settings: settings);

    expect(await _defaultOf(container), isTrue);

    await _signInNext(
      container,
      settings,
      next: Completer<UserSettings>().future,
    );

    expect(await _defaultOf(container), isFalse);
  });

  test("the onboarding save writes the next player's own settings, never the "
      "last player's", () async {
    final settings = _SettingsRepository(Future.value(_seen));
    final container = _container(user: _user, settings: settings);

    expect(await _defaultOf(container), isTrue);

    await _signInNext(container, settings, next: Future.value(_hidden));
    await container.read(_saveShownProvider.future);

    // The PUT replaces the whole row, so it carries the next player's own
    // choices with only the switch turned on.
    expect(settings.saved.single, _hidden.copyWith(isShownToSpectators: true));
  });

  test('signing out fetches no settings, with no token left to send, a read of '
      'them while signed out fails rather than waiting for whoever signs in '
      "next, and the next sign-in fetches that player's own once", () async {
    final settings = _SettingsRepository(Future.value(_seen));
    final container = _container(user: _user, settings: settings);

    // A Settings section still mounted when the player signs out.
    final subscription = container.listen(userSettingsProvider, (_, _) {});

    addTearDown(subscription.close);

    // Once, for the session the cold start resolves to, not first for nobody.
    expect(await _defaultOf(container), isTrue);
    expect(settings.fetchCount, 1);

    _switchTo(container, null);

    expect(await _defaultOf(container), isFalse);
    expect(settings.fetchCount, 1);

    await expectLater(
      container.read(userSettingsProvider.future),
      throwsStateError,
    );

    settings.answer = Future.value(_hidden);
    _switchTo(container, _nextUser);

    expect(await _defaultOf(container), isFalse);
    expect(settings.fetchCount, 2);
    expect(subscription.read().value, _hidden);
  });

  test('the onboarding save starts from the row the server holds now, not from '
      'one read before another device changed it', () async {
    final settings = _SettingsRepository(Future.value(_seen));
    final container = _container(user: _user, settings: settings);

    await container.read(currentUserProvider.future);
    await container.read(userSettingsProvider.future);

    settings.answer = Future.value(
      _seen.copyWith(isShownToSpectators: false, pieceSet: .alpha),
    );

    await container.read(_saveShownProvider.future);

    expect(
      settings.saved.single,
      _seen.copyWith(isShownToSpectators: true, pieceSet: .alpha),
    );
  });
}
