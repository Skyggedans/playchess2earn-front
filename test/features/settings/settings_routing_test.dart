import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/pages/settings_page.dart';
import 'package:playchess2earn/src/features/settings/presentation/settings_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_nav.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/bundled_fonts.dart';
import '../../support/settings_fixture.dart';

/// `/settings/<slug>` is the address a notification, a help page and the
/// sidebar itself all link to: the slug is part of the product, not an
/// implementation detail of the page.
final _t = AppLocale.en.buildSync().settings;

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

Future<void> _pumpAt(WidgetTester tester, String path) async {
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(
        path: '/settings',
        builder: (context, state) => const Scaffold(body: SettingsPage()),
        routes: [
          GoRoute(
            path: ':section',
            builder: (context, state) => Scaffold(
              body: SettingsPage(sectionSlug: state.pathParameters['section']),
            ),
          ),
        ],
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _player),
        settingsRepositoryProvider.overrideWithValue(StubSettingsRepository()),
        walletBalanceProvider.overrideWith(
          (ref) => Completer<WalletBalance>().future,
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

/// The section the sidebar is drawing as the selected one.
SettingsSection _selected(WidgetTester tester) =>
    tester.widget<SettingsNav>(find.byType(SettingsNav)).selected;

void main() {
  setUpAll(loadBundledFonts);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the slug ladder', () {
    test('every section answers to its own slug and no other', () {
      for (final section in SettingsSection.values) {
        expect(SettingsSection.fromSlug(section.slug), section);
      }

      expect(
        SettingsSection.values.map((s) => s.slug).toSet(),
        hasLength(SettingsSection.values.length),
      );
    });

    // A URL somebody typed, or one the product used to publish: it opens the
    // screen rather than a blank frame or a crash.
    test('a missing or unknown slug opens the profile', () {
      expect(SettingsSection.fromSlug(null), SettingsSection.profile);
      expect(SettingsSection.fromSlug(''), SettingsSection.profile);
      expect(
        SettingsSection.fromSlug('notifications/'),
        SettingsSection.profile,
      );
      expect(
        SettingsSection.fromSlug('responsible_play'),
        SettingsSection.profile,
      );
    });

    // The slug a link in the wild carries: hyphenated, not camel-cased.
    test('the two-word sections are hyphenated', () {
      expect(SettingsSection.responsiblePlay.slug, 'responsible-play');
      expect(SettingsSection.closeAccount.slug, 'close-account');
    });
  });

  group('the page', () {
    testWidgets('opens the section its URL names', (tester) async {
      await _pumpAt(tester, '/settings/notifications');

      expect(_selected(tester), SettingsSection.notifications);
      expect(find.text(_t.notifications.weeklyDigest), findsOneWidget);
    });

    testWidgets('opens the profile on the bare path', (tester) async {
      await _pumpAt(tester, '/settings');

      expect(_selected(tester), SettingsSection.profile);
    });

    testWidgets('opens the profile on a slug it does not know', (tester) async {
      await _pumpAt(tester, '/settings/not-a-section');

      expect(_selected(tester), SettingsSection.profile);
    });

    testWidgets('follows the sidebar into the next section', (tester) async {
      await _pumpAt(tester, '/settings/notifications');

      await tester.tap(
        find.descendant(
          of: find.byType(SettingsNav),
          matching: find.text(_t.nav.privacy),
        ),
      );
      await tester.pumpAndSettle();

      expect(_selected(tester), SettingsSection.privacy);
      expect(find.text(_t.privacy.showRatings), findsOneWidget);
    });
  });
}
