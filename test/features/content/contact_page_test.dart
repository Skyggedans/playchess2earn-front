import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart';

import '../../support/fake_support_chat.dart';
import '../../support/pump_at.dart';

void main() {
  final t = AppLocale.en.buildSync().content.contact;

  late FakeSupportChat chat;

  setUp(() => chat = FakeSupportChat());

  Future<void> pump(WidgetTester tester, {double width = 1280}) => pumpAtWidth(
    tester,
    width,
    const SingleChildScrollView(child: ContactPage()),
    scope: (shell) => ProviderScope(
      overrides: [supportChatBridgeProvider.overrideWithValue(chat)],
      child: shell,
    ),
  );

  testWidgets('the page names itself and every way to reach us', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text(t.title), findsOneWidget);
    expect(find.text(t.chat.title), findsOneWidget);
    expect(find.text(t.email.title), findsOneWidget);
    expect(find.text(t.sponsorship.title), findsOneWidget);
  });

  testWidgets('the chat button opens the support chat', (tester) async {
    await pump(tester);

    await tester.tap(find.text(t.chat.cta));
    await tester.pump();

    expect(chat.opened, [null]);
  });

  testWidgets('the address to write to is info@ and a live link', (
    tester,
  ) async {
    await pump(tester, width: 390);

    final address = find.text('info@playinchess.com');

    expect(address, findsOneWidget);

    final isClickable = tester
        .widgetList<MouseRegion>(
          find.ancestor(of: address, matching: find.byType(MouseRegion)),
        )
        .any((region) => region.cursor == SystemMouseCursors.click);

    expect(isClickable, isTrue);
  });

  testWidgets('the address can be copied, and the page says it was', (
    tester,
  ) async {
    final copied = <String>[];

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }

        return null;
      },
    );

    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pump(tester);

    await tester.tap(find.text(t.email.copy));
    await tester.pump();

    expect(copied, ['info@playinchess.com']);
    expect(find.text(t.email.copied), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));

    expect(find.text(t.email.copy), findsOneWidget);
  });

  testWidgets('brands are offered the sponsor page and a mail of their own', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text(t.sponsorship.see), findsOneWidget);
    expect(find.text(t.sponsorship.write), findsOneWidget);
  });

  testWidgets('there is no in-app way back — back is the browser\'s', (
    tester,
  ) async {
    await pump(tester);

    expect(find.textContaining('Back to'), findsNothing);
  });
}
