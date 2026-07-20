import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';

Future<void> _pump(WidgetTester tester, Widget card) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(body: card),
    ),
  );
}

void main() {
  testWidgets('renders a plain-text title', (tester) async {
    await _pump(
      tester,
      const PfCard(title: 'Your funnel', child: Text('body')),
    );

    expect(find.text('Your funnel'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
  });

  testWidgets('renders a rich titleWidget', (tester) async {
    await _pump(
      tester,
      const PfCard(
        titleWidget: Row(
          mainAxisSize: .min,
          children: [Text('Your invites'), SizedBox(width: 6), Text('8')],
        ),
        child: Text('body'),
      ),
    );

    expect(find.text('Your invites'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
  });

  testWidgets('renders the action beside the title', (tester) async {
    await _pump(
      tester,
      const PfCard(
        title: 'Your invites',
        action: Text('Private · only you see this'),
        child: Text('body'),
      ),
    );

    expect(find.text('Private · only you see this'), findsOneWidget);
  });

  testWidgets('renders no header when neither title is given', (tester) async {
    await _pump(tester, const PfCard(child: Text('body')));

    expect(find.text('body'), findsOneWidget);
  });

  test('asserts when both title and titleWidget are passed', () {
    expect(
      () => PfCard(
        title: 'a',
        titleWidget: const Text('b'),
        child: const Text('body'),
      ),
      throwsAssertionError,
    );
  });
}
