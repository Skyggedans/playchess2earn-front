import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_methods.dart';

/// The sign-in buttons are the ways that work (EG-721).
///
/// Apple, X and Meta were drawn beside Google and answered a press with "not
/// available yet": the back has Google and the wallet, nothing else. A button
/// that leads nowhere on the first page a newcomer sees costs more than the
/// row looks.
void main() {
  testWidgets('only a provider the server knows is offered', (tester) async {
    var googlePresses = 0;

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 420,
              child: SocialRow(onGoogle: () => googlePresses++),
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    final methods = t.auth.methods;

    expect(find.text(methods.google), findsOneWidget);
    expect(find.text('Apple'), findsNothing);
    expect(find.text('X'), findsNothing);
    expect(find.text('Meta'), findsNothing);

    await tester.tap(find.text(methods.google));

    expect(googlePresses, 1);
  });
}
