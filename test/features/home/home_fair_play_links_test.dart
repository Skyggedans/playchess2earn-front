import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// EG-772: "How it works" in the form's fair-play note and the footer's
/// "Fair-play & anti-cheat" both scrolled down to the player's own stats — a
/// block that says nothing about fair play. Both now open the explainer.
Future<(GoRouter, ProviderContainer)> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: HomePage()),
      ),
      GoRoute(
        path: '/fair-play',
        builder: (_, _) => const Scaffold(body: Text('the explainer')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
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

  await tester.pump(const Duration(milliseconds: 100));

  final container = ProviderScope.containerOf(
    tester.element(find.byType(HomePage)),
  );

  return (router, container);
}

/// The tap target of the fair-play note's "How it works" span.
TapGestureRecognizer? _howItWorks(WidgetTester tester) {
  final label = t.home.cg.fairPlayHowItWorks;

  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    TapGestureRecognizer? found;

    text.text.visitChildren((span) {
      if (span is TextSpan && span.text == label) {
        found = span.recognizer as TapGestureRecognizer?;

        return false;
      }

      return true;
    });

    if (found != null) return found;
  }

  return null;
}

void main() {
  testWidgets('the fair-play note\'s How it works opens the explainer', (
    tester,
  ) async {
    final (router, container) = await _pump(tester);
    final draft = container.read(newGameDraftProvider);

    // The note, and its link, are drawn under a recorded draft only.
    container
        .read(newGameDraftProvider.notifier)
        .update(draft.copyWith(recordable: true));
    await tester.pump();

    final link = _howItWorks(tester);

    expect(link, isNotNull);

    link!.onTap!();
    await tester.pump();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/fair-play');
  });

  testWidgets('the footer\'s Fair-play & anti-cheat opens the explainer', (
    tester,
  ) async {
    final (router, _) = await _pump(tester);

    final entry = find.descendant(
      of: find.byType(FooterBlock),
      matching: find.text(t.home.footer.fairPlay),
    );

    await tester.ensureVisible(entry);
    await tester.pump();

    await tester.tap(entry);
    await tester.pump();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/fair-play');
  });
}
