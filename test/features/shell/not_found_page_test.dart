import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/pages/not_found_page.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_support_chat.dart';

const _user = User(id: 7, email: 'a@example.com', nickname: 'winged004');

late FakeSupportChat _chat;

GoRouter _buildRouter() => GoRouter(
  initialLocation: '/404',
  routes: [
    GoRoute(
      path: '/404',
      builder: (_, _) => const Scaffold(body: NotFoundPage()),
    ),
    GoRoute(
      path: '/',
      builder: (_, _) => const Scaffold(body: Text('lobby')),
    ),
    GoRoute(
      path: '/@me/:tab',
      builder: (_, _) => const Scaffold(body: Text('profile-tab')),
    ),
  ],
);

Future<void> _pump(WidgetTester tester, GoRouter router, {User? user}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        supportChatBridgeProvider.overrideWithValue(_chat),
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
  final l10n = AppLocale.en.buildSync().shell.notFound;

  setUp(() => _chat = FakeSupportChat());

  testWidgets('telling support about the link opens the chat about it', (
    tester,
  ) async {
    await _pump(tester, _buildRouter(), user: _user);

    await tester.tap(find.text(l10n.support));
    await tester.pumpAndSettle();

    expect(_chat.opened, [l10n.supportSubject]);
  });

  testWidgets('renders the mockup copy around the 4♞4 code', (tester) async {
    await _pump(tester, _buildRouter(), user: _user);

    // The knight replaces the middle digit, so the code renders as two 4s.
    expect(find.text('4'), findsNWidgets(2));
    expect(find.text(l10n.title), findsOneWidget);
    expect(find.text(l10n.message), findsOneWidget);
    expect(find.text(l10n.support), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('its lobby action is a destination, never a "Back to" link', (
    tester,
  ) async {
    await _pump(tester, _buildRouter(), user: _user);

    expect(find.textContaining('Back to'), findsNothing);
    expect(find.text('Go to the lobby'), findsOneWidget);
  });

  testWidgets('the lobby action returns to the home lobby', (tester) async {
    final router = _buildRouter();

    await _pump(tester, router, user: _user);

    await tester.tap(find.text(l10n.lobby));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });

  testWidgets('"My games" opens the profile games tab', (tester) async {
    final router = _buildRouter();

    await _pump(tester, router, user: _user);

    await tester.tap(find.text(l10n.myGames));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/@me/games');
  });

  testWidgets('a guest is not offered the games tab', (tester) async {
    await _pump(tester, _buildRouter());

    expect(find.text(l10n.lobby), findsOneWidget);
    expect(find.text(l10n.myGames), findsNothing);
  });
}
