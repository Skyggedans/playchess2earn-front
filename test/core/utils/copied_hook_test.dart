import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';

class _Host extends HookWidget {
  const _Host();

  @override
  Widget build(BuildContext context) {
    final (isCopied, copy) = useCopied();

    return Directionality(
      textDirection: .ltr,
      child: GestureDetector(
        onTap: () => copy('https://example.test/g1'),
        child: Text(isCopied ? 'copied' : 'copy'),
      ),
    );
  }
}

void main() {
  late List<MethodCall> clipboardCalls;

  setUp(() {
    clipboardCalls = [];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') clipboardCalls.add(call);

          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('copying writes the clipboard and flips the flag', (
    tester,
  ) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.byType(GestureDetector));
    await tester.pump();

    expect(find.text('copied'), findsOneWidget);
    expect(clipboardCalls.single.arguments['text'], 'https://example.test/g1');

    await tester.pump(const Duration(milliseconds: 1700));
  });

  testWidgets('the flag falls back once the window passes', (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.byType(GestureDetector));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));

    expect(find.text('copy'), findsOneWidget);
  });

  // The teardown has to *cancel*. `Future.delayed(...).ignore` only silences the
  // future's errors: the reset still fired against a disposed ValueNotifier,
  // and the only reason nobody saw the assertion was that `ignore` ate it.
  // Ending the test with the countdown still armed is what catches that — the
  // binding fails on a timer outliving the tree.
  testWidgets('unmounting mid-countdown cancels the countdown', (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.byType(GestureDetector));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
  });
}
