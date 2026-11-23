import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';

/// Pumps [child] in the app's theme and locale at a known **window** width —
/// the width a browser or a device reports, the same number the mockups use.
///
/// The tree is wrapped in [GlobalUiScale], because the app is: the layout below
/// it measures `width / GlobalUiScale.factor`, so a 390 phone reaches it as 325
/// logical pixels. Without this the helper pumped a space the app never renders
/// in, and every breakpoint assertion was off by that factor.
///
/// Pass `isScaled: false` for a test about a widget's *own* layout arithmetic
/// rather than about a device width — and for the callers still carrying
/// unscaled baselines, which are marked where they are.
///
/// Pass [locale] to lay the page out in another of the app's languages — `ar`
/// for a right-to-left pass (EG-804).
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
  bool isScaled = true,
  Locale? locale,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final shell = TranslationProvider(
    child: MaterialApp(
      theme: darkTheme,
      locale: locale,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: AppLanguage.supportedLocales,
      builder: isScaled
          ? (context, shell) => GlobalUiScale(child: shell)
          : null,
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
