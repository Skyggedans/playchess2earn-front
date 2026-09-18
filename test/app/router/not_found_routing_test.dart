import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/maintenance/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The expression the router's `errorBuilder` evaluates, verbatim.
///
/// Driving the real [GoRouter] would be the fuller test, but its first build
/// boots the whole application shell — talker, the SEO observer, the eager root
/// providers — and what is under test here is the composition, not go_router's
/// dispatch. The address-bar behaviour that motivated the change is a property
/// of using `errorBuilder` at all rather than of this widget.
Future<void> _pump(WidgetTester tester, String location) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        geoStatusProvider.overrideWith((ref) => Completer<GeoStatus>().future),
        maintenanceStatusProvider.overrideWith(
          (ref) => Completer<MaintenanceStatus>().future,
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: RootShellRouteData.wrapGates(
            location,
            null,
            const NotFoundPage(),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('an unknown URL gets the not-found page', (tester) async {
    await _pump(tester, '/no/such/page');

    expect(find.byType(NotFoundPage), findsOneWidget);
  });

  /// It used to be rendered by redirecting to /404, which threw away the only
  /// copy of the typo somebody might want to correct and moved every dead link
  /// to one address. Rendered in place, it keeps the app's chrome — and, at the
  /// router, the address that was actually asked for.
  testWidgets('with the app chrome around it, not bare', (tester) async {
    await _pump(tester, '/no/such/page');

    expect(find.byType(MainScaffold), findsOneWidget);
  });

  /// The not-found page must not be the one page in the app with no walls in
  /// front of it: an outage outranks a dead link.
  testWidgets('and behind the same walls as every other page', (tester) async {
    await _pump(tester, '/no/such/page');

    expect(find.byType(MaintenanceGate), findsOneWidget);
    expect(find.byType(GeoGate), findsOneWidget);
    expect(find.byType(LockGate), findsOneWidget);
  });
}
