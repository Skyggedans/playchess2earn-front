import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart';

import '../../support/pump_at.dart';

void main() {
  final t = AppLocale.en.buildSync().content.careers;

  testWidgets('the page says who we are and how we work', (tester) async {
    await pumpAtWidth(tester, 1280, const CareersPage());

    expect(find.text(t.title), findsOneWidget);
    expect(find.text(t.who.title), findsOneWidget);
    expect(find.text(t.how.title), findsOneWidget);
  });

  testWidgets('it says plainly that nothing is open right now', (tester) async {
    await pumpAtWidth(tester, 1280, const CareersPage());

    expect(find.text('No open positions right now'), findsOneWidget);
  });

  testWidgets('the address to write to is a live link to info@', (
    tester,
  ) async {
    await pumpAtWidth(tester, 390, const CareersPage());

    final address = find.text('info@playinchess.com');

    expect(address, findsOneWidget);

    final isClickable = tester
        .widgetList<MouseRegion>(
          find.ancestor(of: address, matching: find.byType(MouseRegion)),
        )
        .any((region) => region.cursor == SystemMouseCursors.click);

    expect(isClickable, isTrue);
    expect(CareersPage.writeToUs.scheme, 'mailto');
    expect(CareersPage.writeToUs.path, 'info@playinchess.com');
  });

  testWidgets('there is no in-app way back — back is the browser\'s', (
    tester,
  ) async {
    await pumpAtWidth(tester, 1280, const CareersPage());

    expect(find.textContaining('Back to'), findsNothing);
  });
}
