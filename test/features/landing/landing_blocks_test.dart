import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/faq_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/public_nav_block.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the FAQ opens the first item by default and toggles on tap', (
    tester,
  ) async {
    await _pump(tester, const FaqBlock());

    final firstAnswer = find.textContaining('skill-based: chess has no random');

    // The first item is open by default.
    expect(firstAnswer, findsOneWidget);

    // Tapping the open question collapses it.
    await tester.tap(find.textContaining('Is this legal?'));
    await tester.pumpAndSettle();

    expect(firstAnswer, findsNothing);
  });

  testWidgets('the public nav wires its three actions', (tester) async {
    var started = 0;
    var signedIn = 0;
    var watched = 0;

    await _pump(
      tester,
      PublicNav(
        onStart: () => started++,
        onSignIn: () => signedIn++,
        onWatch: () => watched++,
      ),
    );

    await tester.tap(find.text('Start playing'));
    await tester.tap(find.text('Sign in'));
    await tester.tap(find.text('Watch a live game'));
    await tester.pump();

    expect(started, 1);
    expect(signedIn, 1);
    expect(watched, 1);
  });
}
