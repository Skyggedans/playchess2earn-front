import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

Future<void> _pump(WidgetTester tester, EventClass eventClass) =>
    tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: EventClassChip(
              key: E2eKeys.eventClassChip('tourney000001'),
              eventClass,
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('each class is named for what it is', (tester) async {
    for (final (eventClass, label) in [
      (EventClass.casual, 'Casual'),
      (EventClass.rated, 'Rated'),
      (EventClass.youth, 'Youth'),
    ]) {
      await _pump(tester, eventClass);

      expect(find.text(label), findsOneWidget, reason: '$eventClass');
      expect(find.byKey(E2eKeys.eventClassChip('tourney000001')), findsOne);
    }
  });

  testWidgets('a class nobody can name draws nothing, not a guess', (
    tester,
  ) async {
    await _pump(tester, EventClass.unknown);

    expect(find.byType(Text), findsNothing);
    expect(find.byType(Container), findsNothing);
  });
}
