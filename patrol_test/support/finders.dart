import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';

import 'waits.dart';

/// Every [Text] under [key], joined with " | ", or null while [key] is not on
/// screen.
String? textUnder(Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );

  if (texts.evaluate().isEmpty) return null;

  return texts.evaluate().map((e) => (e.widget as Text).data ?? '').join(' | ');
}

/// The gold button reading [label] (the last one, when a dialog stands over a
/// page that has one of its own).
Finder goldButton(String label) => find.widgetWithText(GoldButton, label).last;

/// Whether the gold button reading [label] is on screen and can be pressed:
/// a button without an action is drawn at under full opacity.
bool isGoldEnabled(String label) {
  final button = find.widgetWithText(GoldButton, label);

  if (button.evaluate().isEmpty) return false;

  final drawn = find.descendant(
    of: button.last,
    matching: find.byType(Opacity),
  );

  return drawn.evaluate().isNotEmpty &&
      (drawn.evaluate().first.widget as Opacity).opacity == 1;
}

/// Waits for [finder] to match nothing.
Future<void> waitGone(PatrolIntegrationTester $, Finder finder, String what) =>
    waitUntil($, () => finder.evaluate().isEmpty, () => '$what to go');

/// Waits for the gold button reading [label] to be enabled, then presses it.
Future<void> pressGold(PatrolIntegrationTester $, String label) async {
  await waitUntil(
    $,
    () => isGoldEnabled(label),
    () => 'the "$label" button to be on screen and enabled',
  );
  await $.tester.ensureVisible(goldButton(label));
  await $.pump();
  await $(goldButton(label)).tap();
}

/// [plain] digits with a thousands comma, the way the app prints money.
String groupedMoney(String plain) =>
    plain.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
