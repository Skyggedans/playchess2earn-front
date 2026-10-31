import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/pages/settings_page.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_nav.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/bundled_fonts.dart';
import '../../support/settings_fixture.dart';

/// Notifications is the long one: eight matrix rows plus the digest, well past
/// the fold of any window the page is read in.
final _t = AppLocale.en.buildSync().settings;

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

/// A desktop window, short enough that a long section does not fit it — which
/// is the only situation the sidebar's behaviour is visible in.
const _window = Size(1280, 700);

Future<void> _pump(
  WidgetTester tester, {
  String section = 'notifications',
  Size window = _window,
}) async {
  await tester.binding.setSurfaceSize(window);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/settings/$section',
    routes: [
      GoRoute(
        path: '/settings/:section',
        // A Scaffold because the shell supplies one in the app: outside a
        // Material the text falls back to the placeholder face, which runs
        // nearly twice as wide and overflows a sidebar that fits.
        builder: (context, state) => Scaffold(
          body: SettingsPage(sectionSlug: state.pathParameters['section']),
        ),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _player),
        settingsRepositoryProvider.overrideWithValue(StubSettingsRepository()),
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

/// The vertical offset of the digest row — the section's last — as a witness
/// that the section itself moved.
double _digestTop(WidgetTester tester) =>
    tester.getRect(find.text(_t.notifications.weeklyDigest)).top;

void main() {
  // The sidebar is 230px of real type: the placeholder face runs nearly twice
  // as wide as Lato and overflows a row that fits in the product.
  setUpAll(loadBundledFonts);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the section navigation stays put while a long section scrolls', (
    tester,
  ) async {
    await _pump(tester);

    final navBefore = tester.getRect(find.byType(SettingsNav));
    final digestBefore = _digestTop(tester);

    expect(navBefore.top, greaterThanOrEqualTo(0));

    await tester.drag(
      find.text(_t.notifications.types.yourMove.label),
      const Offset(0, -400),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    // The section moved…
    expect(
      _digestTop(tester),
      lessThan(digestBefore),
      reason: 'the long section must scroll, or the test proves nothing',
    );
    // …and the navigation did not.
    expect(tester.getRect(find.byType(SettingsNav)), navBefore);
  });

  // The deliberate other half of the mockup's rule
  // (`@media (max-width: 860px) { .st-nav { position: static } }`): below the
  // tablet rung the sidebar is a horizontal strip above the section, and a
  // strip pinned over a scrolling page would eat the top of a phone screen.
  testWidgets('on a compact layout the strip scrolls away with the page', (
    tester,
  ) async {
    await _pump(tester, window: const Size(700, 900));

    final navBefore = tester.getRect(find.byType(SettingsNav));

    await tester.drag(
      find.text(_t.notifications.types.yourMove.label),
      const Offset(0, -200),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.byType(SettingsNav)).top,
      lessThan(navBefore.top),
    );
  });
}
