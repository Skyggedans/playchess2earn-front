import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/create_game_form.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// EG-721, the mobile pass: the card's head gave its title and the note beside
/// it half the row each, so on a 390 px phone the title — the one thing on the
/// row that says what the card is — read "Create a ga…" while the note had
/// room to spare.
void main() {
  testWidgets('on a phone the card\'s title gets more of the head than the '
      'note beside it', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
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
            home: Scaffold(
              body: SingleChildScrollView(
                child: CreateGameForm(balance: 500, onAddFunds: (_) {}),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));

    final title = tester.getSize(find.text(t.home.cg.title)).width;
    final note = tester.getSize(find.text(t.home.cg.allOptions)).width;

    // A share, not a pixel figure: the test font is about twice as wide as
    // the product's, so only the proportion carries over.
    expect(title, greaterThan(note * 1.4));
    expect(tester.takeException(), isNull);
  });
}
