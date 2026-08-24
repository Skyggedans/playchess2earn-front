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
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_button.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

class _EmptyRepository implements NotificationsRepository {
  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => const <Notification>[].lock;

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> clearAll() async {}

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

Future<void> _pump(
  WidgetTester tester, {
  required Size surface,
  required List<String> visited,
  User? user = _viewer,
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const Scaffold(appBar: null, body: NotificationsButton()),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) {
          visited.add(state.uri.path);

          return const Scaffold(body: Text('notifications page'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _EmptyRepository(),
        ),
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
}

void main() {
  testWidgets('on a phone the bell opens the notifications page', (
    tester,
  ) async {
    // The dropdown is a fixed 404px. On a 390px phone it was drawn wider than
    // the viewport it was covering, which is why the compact branch exists.
    final visited = <String>[];

    await _pump(tester, surface: const Size(390, 800), visited: visited);

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(visited, ['/notifications']);
    expect(find.byType(NotificationsCard), findsNothing);
  });

  testWidgets('on a desktop window the bell opens the dropdown in place', (
    tester,
  ) async {
    final visited = <String>[];

    await _pump(tester, surface: const Size(1440, 900), visited: visited);

    await tester.tap(find.byType(NotificationsButton));
    await tester.pumpAndSettle();

    expect(visited, isEmpty);
    expect(find.byType(NotificationsCard), findsOneWidget);
  });

  testWidgets('a signed-out visitor gets no bell at all', (tester) async {
    await _pump(
      tester,
      surface: const Size(1440, 900),
      visited: <String>[],
      user: null,
    );

    expect(find.byIcon(Icons.notifications), findsNothing);
  });
}
