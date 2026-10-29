import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

Future<void> _pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: HomePage()),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('renders at desktop width', (tester) async {
    await _pumpAt(tester, const Size(1280, 900));

    expect(tester.takeException(), isNull);
  });

  testWidgets('renders at phone width', (tester) async {
    await _pumpAt(tester, const Size(390, 800));

    expect(tester.takeException(), isNull);
  });

  testWidgets('a tablet keeps the form above the lobby', (tester) async {
    // The mockup stacks form + lobby all the way up to a laptop: an iPad in
    // portrait gets the single column, not a squeezed side-by-side.
    //
    // This harness sets the view directly, so the size is the logical space —
    // an 834 iPad reaches the layout as 695 of it.
    await _pumpAt(tester, const Size(834 / 1.2, 1100));

    final form = tester.getTopLeft(find.byType(CreateGameForm));
    final lobby = tester.getTopLeft(find.byType(LobbyBoard));

    expect(form.dx, lobby.dx);
    expect(lobby.dy, greaterThan(form.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a desktop puts the form beside the lobby', (tester) async {
    await _pumpAt(tester, const Size(1440, 1100));

    final form = tester.getTopLeft(find.byType(CreateGameForm));
    final lobby = tester.getTopLeft(find.byType(LobbyBoard));

    expect(form.dy, lobby.dy);
    expect(lobby.dx, greaterThan(form.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('greets without a name rather than the mockup one', (
    tester,
  ) async {
    // With no signed-in user the hero used to greet everybody as 'winged004',
    // the placeholder from the design file.
    await _pumpAt(tester, const Size(1280, 900));

    expect(find.textContaining('winged004'), findsNothing);
  });
}
