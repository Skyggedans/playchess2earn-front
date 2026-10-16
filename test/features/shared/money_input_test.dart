import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

Future<void> _pump(
  WidgetTester tester, {
  double value = 0,
  ValueChanged<double>? onChanged,
  String? errorText,
  bool isEnabled = true,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: MoneyInput(
          label: 'Prize fund',
          value: value,
          onChanged: onChanged ?? (_) {},
          errorText: errorText,
          isEnabled: isEnabled,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a money field starts from digits it can parse back', (
    tester,
  ) async {
    // Money elsewhere reads `1,500`; the field filters to digits and a dot,
    // so a grouped start would be mangled the moment it was edited.
    final changes = <double>[];

    await _pump(tester, value: 1500, onChanged: changes.add);

    expect(find.text('1500'), findsOneWidget);
    expect(find.text('1,500'), findsNothing);

    await tester.enterText(find.byType(TextFormField), '2500');

    expect(changes, [2500]);
  });

  testWidgets('clearing the field reports zero, not the last amount', (
    tester,
  ) async {
    final changes = <double>[];

    await _pump(tester, onChanged: changes.add);

    await tester.enterText(find.byType(TextFormField), '500');
    await tester.enterText(find.byType(TextFormField), '');
    await tester.enterText(find.byType(TextFormField), '.');

    expect(changes, [500, 0, 0]);
  });

  testWidgets('a zero starts as an empty field, not a typed 0', (tester) async {
    await _pump(tester);

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('letters never reach the field or the listener', (tester) async {
    final changes = <double>[];

    await _pump(tester, onChanged: changes.add);

    await tester.enterText(find.byType(TextFormField), 'abc');

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(changes, isEmpty);
  });

  testWidgets('an error text is drawn under the field', (tester) async {
    await _pump(tester, errorText: 'Too small');

    final error = tester.getCenter(find.text('Too small'));
    final field = tester.getCenter(find.byType(TextField));

    expect(find.text('Too small'), findsOneWidget);
    expect(error.dy, greaterThan(field.dy));
  });

  testWidgets('a disabled field takes no input', (tester) async {
    await _pump(tester, isEnabled: false);

    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });
}
