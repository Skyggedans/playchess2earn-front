import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/responsible/application/reality_check_provider.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');
const _startedAtKey = 'responsible_session_started_at';

Future<ProviderContainer> _container({
  int? realityCheckMinutes = 60,
  Duration? sittingStartedAgo,
}) async {
  SharedPreferences.setMockInitialValues({
    if (sittingStartedAgo != null)
      _startedAtKey: DateTime.now()
          .subtract(sittingStartedAgo)
          .millisecondsSinceEpoch,
  });

  final repository = FakeResponsibleRepository(
    initial: FakeResponsibleRepository.defaultState().copyWith(
      realityCheckMinutes: realityCheckMinutes,
    ),
  );

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
      responsibleRepositoryProvider.overrideWith((ref) => repository),
    ],
  );

  addTearDown(container.dispose);

  // Let the state load and the stored anchor come back.
  container.listen(realityCheckSessionProvider, (_, _) {});
  await container.read(responsibleProvider.future);
  await container.pump();
  await container.pump();

  return container;
}

void main() {
  test('with the reminder off nothing is ever due', () async {
    final container = await _container(
      realityCheckMinutes: null,
      sittingStartedAgo: const Duration(hours: 3),
    );

    expect(container.read(isRealityCheckDueProvider), isFalse);
  });

  test('nothing is due before the first game', () async {
    final container = await _container();

    expect(container.read(realityCheckSessionProvider).startedAt, isNull);
    expect(container.read(isRealityCheckDueProvider), isFalse);
  });

  test('a sitting that has just started is not due yet', () async {
    final container = await _container(
      sittingStartedAgo: const Duration(minutes: 10),
    );

    expect(container.read(isRealityCheckDueProvider), isFalse);
  });

  test('the reminder comes due once the interval has passed', () async {
    final container = await _container(
      sittingStartedAgo: const Duration(minutes: 61),
    );

    expect(container.read(isRealityCheckDueProvider), isTrue);
  });

  test('a longer interval is respected, not rounded down', () async {
    final container = await _container(
      realityCheckMinutes: 120,
      sittingStartedAgo: const Duration(minutes: 61),
    );

    expect(container.read(isRealityCheckDueProvider), isFalse);
  });

  test('showing it restarts the interval rather than repeating', () async {
    final container = await _container(
      sittingStartedAgo: const Duration(minutes: 61),
    );

    container.read(realityCheckSessionProvider.notifier).markShown();

    expect(container.read(isRealityCheckDueProvider), isFalse);
    // The sitting itself is untouched: the reminder says how long you have been
    // playing, not how long since it last spoke.
    expect(container.read(realityCheckSessionProvider).startedAt, isNotNull);
  });

  test('a sitting from yesterday is not this one', () async {
    final container = await _container(
      sittingStartedAgo: const Duration(hours: 20),
    );

    expect(container.read(realityCheckSessionProvider).startedAt, isNull);
  });

  test('taking a break clears the clock and pauses money play', () async {
    final container = await _container(
      sittingStartedAgo: const Duration(minutes: 61),
    );

    container.read(moneyPlayPauseProvider.notifier).startBreather();
    await container.read(realityCheckSessionProvider.notifier).reset();

    expect(container.read(realityCheckSessionProvider).startedAt, isNull);
    expect(container.read(isRealityCheckDueProvider), isFalse);
    expect(container.read(isMoneyPlayBlockedProvider), isTrue);
  });

  test('the breather is ten minutes, and nothing longer', () async {
    final container = await _container();

    container.read(moneyPlayPauseProvider.notifier).startBreather();

    final until = container.read(moneyPlayPauseProvider)!;

    expect(
      until.difference(DateTime.now()).inMinutes,
      closeTo(MoneyPlayPause.breather.inMinutes, 1),
    );
  });

  test('an ended breather stops blocking money play', () async {
    final container = await _container();

    container.read(moneyPlayPauseProvider.notifier).startBreather();
    container.read(moneyPlayPauseProvider.notifier).clear();

    expect(container.read(isMoneyPlayBlockedProvider), isFalse);
  });

  test('observing play anchors the sitting', () async {
    final container = await _container();

    await container.read(realityCheckSessionProvider.notifier).observePlay();

    expect(container.read(realityCheckSessionProvider).startedAt, isNotNull);
  });
}
