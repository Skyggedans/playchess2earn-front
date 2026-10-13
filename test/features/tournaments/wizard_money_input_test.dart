import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_atoms.dart';

void main() {
  testWidgets('a money field starts from digits it can parse back', (
    tester,
  ) async {
    // Money elsewhere reads `1,500`; the field filters to digits and a dot,
    // so a grouped start would be mangled the moment it was edited.
    final changes = <double>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: WizardMoneyInput(
            label: 'Prize fund',
            value: 1500,
            onChanged: changes.add,
          ),
        ),
      ),
    );

    expect(find.text('1500'), findsOneWidget);
    expect(find.text('1,500'), findsNothing);

    await tester.enterText(find.byType(TextFormField), '2500');

    expect(changes, [2500]);
  });
}
