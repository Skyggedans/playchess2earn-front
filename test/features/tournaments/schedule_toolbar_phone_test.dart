import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_toolbar_block.dart';

final _t = AppLocale.en.buildSync().tournaments;

/// EG-721, the mobile pass: on a 390 px phone the Day/Week/Month switch and
/// the List/Timeline switch were put on one row that had no room for both, so
/// "Timeline" ran off the right edge of the page and could not be read.
void main() {
  testWidgets('both switches of the schedule stay on the page on a phone', (
    tester,
  ) async {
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
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: ScheduleToolbarBlock(),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    // Nothing overflowed its row…
    expect(tester.takeException(), isNull);

    // …and the last word of the second switch ends inside the page.
    final page = tester.getRect(find.byType(Scaffold));

    expect(
      tester.getRect(find.text(_t.layout.timeline)).right,
      lessThanOrEqualTo(page.right),
    );
    expect(
      tester.getRect(find.text(_t.view.day)).left,
      greaterThanOrEqualTo(page.left),
    );
  });
}
