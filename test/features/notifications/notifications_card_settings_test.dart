import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_card.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/settings_fixture.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

final _t = AppLocale.en.buildSync();

class _OneRowRepository implements NotificationsRepository {
  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async =>
      (page == 0
              ? [
                  Notification(
                    id: 1,
                    type: .tournamentPrizeWon,
                    createdAt: DateTime.now(),
                    message: 'Something happened',
                    read: true,
                    link: '/tournament/t1',
                  ),
                ]
              : <Notification>[])
          .lock;

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> decline(Notification notification) async {}

  @override
  Future<void> delete(Notification notification) async {}

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(Notification notification) async {}
}

Future<({StubSettingsRepository settings, List<String> visited})> _pump(
  WidgetTester tester,
) async {
  await tester.binding.setSurfaceSize(const Size(500, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final settings = StubSettingsRepository();
  final visited = <String>[];

  late final GoRouter router;

  router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        // The card in a route of its own, as the bell's dropdown draws it, so
        // the card closing itself takes down that route and not the page.
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => Align(
                  alignment: .topLeft,
                  child: Material(
                    child: NotificationsCard(
                      onOpenSettings: () =>
                          router.go('/settings/notifications'),
                    ),
                  ),
                ),
              ),
              child: const Text('bell'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/settings/:section',
        builder: (_, state) {
          visited.add(state.uri.path);

          return const Scaffold(body: Text('settings page'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _viewer),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _OneRowRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(settings),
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

  await tester.pumpAndSettle();
  await tester.tap(find.text('bell'));
  await tester.pumpAndSettle();

  return (settings: settings, visited: visited);
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(
    find.byTooltip(_t.notifications.notificationsCard.settingsTooltip),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the gear must open the push / email matrix inside the '
      'dropdown instead of leaving for Settings', (tester) async {
    final pumped = await _pump(tester);

    await _openSettings(tester);

    final card = find.byType(DropdownCard);

    expect(pumped.visited, isEmpty);
    expect(
      find.descendant(
        of: card,
        matching: find.text(_t.notifications.settingsPanel.title),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text(_t.settings.notifications.types.yourMove.label),
      ),
      findsOneWidget,
    );
    // The panel replaces the feed rather than stacking on it.
    expect(find.bySubtype<NotificationTile>(), findsNothing);
  });

  testWidgets('a switch in the dropdown must save that one channel', (
    tester,
  ) async {
    final pumped = await _pump(tester);

    await _openSettings(tester);

    // The first switch is "Your move" by push, on in the fixture.
    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(pumped.settings.saved, isNotEmpty);
    expect(pumped.settings.saved.last.notifications.yourMove.push, isFalse);
  });

  testWidgets('back must return the dropdown to the feed', (tester) async {
    await _pump(tester);

    await _openSettings(tester);
    await tester.tap(find.byTooltip(_t.notifications.settingsPanel.back));
    await tester.pumpAndSettle();

    expect(find.bySubtype<NotificationTile>(), findsOneWidget);
    expect(find.text(_t.notifications.settingsPanel.title), findsNothing);
  });

  testWidgets('the panel must still lead to the full settings page', (
    tester,
  ) async {
    final pumped = await _pump(tester);

    await _openSettings(tester);
    await tester.tap(find.text(_t.notifications.settingsPanel.moreLink));
    await tester.pumpAndSettle();

    expect(pumped.visited, ['/settings/notifications']);
  });
}
