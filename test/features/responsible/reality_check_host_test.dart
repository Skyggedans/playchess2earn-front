import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/responsible/application/reality_check_provider.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/presentation/reality_check_host.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

void main() {
  // The web E2E's first game page: a running game arrives, the host's effect
  // starts the sitting — and it used to do so inside the build, which riverpod
  // refuses in a debug build ("Tried to modify a provider while the widget
  // tree was building").
  testWidgets('a running game starts the sitting after the build, not in it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    final container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        responsibleRepositoryProvider.overrideWith(
          (ref) => FakeResponsibleRepository(),
        ),
        runningGamesProvider.overrideWith(
          (ref) => Stream.value(IList([GameState(receivedAt: DateTime.now())])),
        ),
      ],
    );

    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => RealityCheckHost(
            navigatorKey: GlobalKey<NavigatorState>(),
            child: child,
          ),
          home: const SizedBox.shrink(),
        ),
      ),
    );

    // The stream's game arrives and the host rebuilds as playing; the start
    // it defers is a zero timer, which fake time only fires when it elapses.
    await tester.pump();
    await tester.pump(Duration.zero);

    expect(tester.takeException(), isNull);
    expect(container.read(realityCheckSessionProvider).startedAt, isNotNull);

    // The host ticks every twenty seconds; unmount it so no timer outlives
    // the test.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
