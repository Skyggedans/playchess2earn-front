import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_tab_bar.dart';

final _menu = AppLocale.en.buildSync().shell.mainMenu;

/// The phone's bottom bar, on the narrowest phone the app is laid out for.
Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(bottomNavigationBar: MainTabBar(location: '/')),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// EG-721, the mobile pass: five tabs share a 390 px bar, and the longest
/// name did not fit its fifth — the bar said "Tourname…" on every page.
void main() {
  testWidgets('every tab is named in full on a phone', (tester) async {
    await _pump(tester);

    for (final label in [
      _menu.play,
      _menu.watch,
      _menu.tournaments,
      _menu.players,
      _menu.profile,
    ]) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );

      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      expect(
        tester.widget<Text>(find.text(label)).overflow,
        isNot(TextOverflow.ellipsis),
        reason: label,
      );
    }

    expect(tester.takeException(), isNull);
  });
}
