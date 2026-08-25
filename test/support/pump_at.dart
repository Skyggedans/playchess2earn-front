import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';

/// Pumps [child] in the app's theme and locale at a known window width.
///
/// Layout tests were each carrying their own copy of this; the copies drifted
/// on the one detail that matters — some reset the view, some only reset the
/// size, and a leaked `physicalSize` silently re-sizes the next test in the
/// file.
Future<void> pumpAtWidth(
  WidgetTester tester,
  double width,
  Widget child, {
  Widget Function(Widget shell)? scope,
  double height = 1400,
  Duration settle = const Duration(milliseconds: 100),
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final shell = TranslationProvider(
    child: MaterialApp(
      theme: darkTheme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: AppLocaleUtils.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  // Riverpod 3 does not export the type of an override list, so the scope is
  // built by the caller rather than assembled from parts here.
  await tester.pumpWidget(scope?.call(shell) ?? shell);

  await tester.pump(settle);
}

/// Pumps [child] inside a box of a known *area* width, on a window wide enough
/// not to clamp it.
///
/// Most layout decisions are about the widget's own room, not the window's, so
/// a test that only sets the window is testing the wrong number — and passes
/// for the wrong reason when the widget is nested.
Future<void> pumpAtArea(
  WidgetTester tester,
  double area,
  Widget child, {
  Widget Function(Widget shell)? scope,
  double window = 1440,
  bool isScrollable = false,
}) async {
  final sized = Align(
    alignment: .topLeft,
    child: SizedBox(width: area, child: child),
  );

  await pumpAtWidth(
    tester,
    window,
    isScrollable ? SingleChildScrollView(child: sized) : sized,
    scope: scope,
  );
}
