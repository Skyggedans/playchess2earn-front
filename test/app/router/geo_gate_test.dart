import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/geo/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

GeoStatus _status(GeoDecision decision) => GeoStatus(
  decision: decision,
  countryCode: 'US',
  countryName: 'United States',
  freePlayAvailable: decision != GeoDecision.blocked,
);

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  required AsyncValue<GeoStatus> geo,
  bool isAcknowledged = false,
}) async {
  // The free-play acknowledgement is persisted; SharedPreferences has no
  // platform channel under `flutter test`.
  SharedPreferences.setMockInitialValues(
    isAcknowledged ? {'flutter.geo_notice_ack_US': true} : {},
  );

  await tester.binding.setSurfaceSize(const Size(1200, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        geoStatusProvider.overrideWith(
          (ref) => switch (geo) {
            AsyncData(:final value) => Future.value(value),
            AsyncError(:final error) => Future<GeoStatus>.error(error),
            // Never completes -> the provider stays in AsyncLoading.
            _ => Completer<GeoStatus>().future,
          },
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: GeoGate(location: location, child: const Text('page body')),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('a blocked visitor gets the wall instead of the app', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncData(_status(GeoDecision.blocked)),
    );

    expect(find.byType(GeoBlockPage), findsOneWidget);
    expect(find.text('page body'), findsNothing);
    expect(find.text('Not available in your region yet'), findsOneWidget);
  });

  testWidgets('the wall names the region it thinks you are in', (tester) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncData(_status(GeoDecision.blocked)),
    );

    expect(
      find.textContaining('United States', findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('the wall covers every ordinary route, catch-all included', (
    tester,
  ) async {
    for (final location in [
      '/',
      '/play',
      '/puzzles',
      '/tournaments',
      '/abc123',
    ]) {
      await _pump(
        tester,
        location: location,
        geo: AsyncData(_status(GeoDecision.blocked)),
      );

      expect(
        find.byType(GeoBlockPage),
        findsOneWidget,
        reason: '$location should be walled',
      );
    }
  });

  testWidgets('the auth flow stays reachable from behind the wall', (
    tester,
  ) async {
    for (final location in [
      '/signin',
      '/signup',
      '/forgot-password',
      '/emailconfirm/abc',
      '/reset-password/abc',
      '/welcome',
      '/eligible-jurisdictions',
      // What somebody refused service agreed to, and what we hold about them.
      '/terms',
      '/privacy',
    ]) {
      await _pump(
        tester,
        location: location,
        geo: AsyncData(_status(GeoDecision.blocked)),
      );

      expect(
        find.text('page body'),
        findsOneWidget,
        reason: '$location must stay reachable',
      );
    }
  });

  /// The regression test for "the wall must not become a freeze". Withdrawals
  /// are deliberately not geo-blocked server-side, so the screens that reach
  /// them must stay reachable here too.
  testWidgets('a blocked visitor can still reach their wallet and settings', (
    tester,
  ) async {
    for (final location in [
      '/@me',
      '/@me/wallet',
      '/settings',
      '/settings/security',
    ]) {
      await _pump(
        tester,
        location: location,
        geo: AsyncData(_status(GeoDecision.blocked)),
      );

      expect(
        find.text('page body'),
        findsOneWidget,
        reason: '$location must stay reachable — a wall is not a freeze',
      );
    }
  });

  /// The single most important test here: getting this backwards takes the
  /// whole product down on one backend hiccup.
  testWidgets('a failed geo lookup renders the app, not the wall', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncError<GeoStatus>(Exception('boom'), StackTrace.empty),
    );

    expect(find.text('page body'), findsOneWidget);
    expect(find.byType(GeoBlockPage), findsNothing);
  });

  testWidgets('a still-resolving lookup renders the app, not the wall', (
    tester,
  ) async {
    await _pump(tester, location: '/', geo: const AsyncLoading<GeoStatus>());

    expect(find.text('page body'), findsOneWidget);
    expect(find.byType(GeoBlockPage), findsNothing);
  });

  testWidgets('an allowed visitor sees the app', (tester) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncData(_status(GeoDecision.allowed)),
    );

    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('a free-play region gets the wall with a way past it', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncData(_status(GeoDecision.freePlayOnly)),
    );

    expect(find.byType(GeoBlockPage), findsOneWidget);
    expect(find.text('Play for free'), findsOneWidget);
  });

  testWidgets('once the free-play notice is taken, the wall stops appearing', (
    tester,
  ) async {
    await _pump(
      tester,
      location: '/',
      geo: AsyncData(_status(GeoDecision.freePlayOnly)),
      isAcknowledged: true,
    );

    expect(find.text('page body'), findsOneWidget);
    expect(find.byType(GeoBlockPage), findsNothing);
  });
}
