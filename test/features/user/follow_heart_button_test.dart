import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/follow_heart_button.dart';

Future<void> _pump(
  WidgetTester tester, {
  required bool isInitiallyFollowing,
  required bool isRowHovered,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: FollowHeartButton(
              userId: 7,
              isInitiallyFollowing: isInitiallyFollowing,
              isRowHovered: isRowHovered,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// The gate the feature turns on: `isShown = isFollowing || isRowHovered`,
/// realised as `AnimatedOpacity.opacity` (visible) + `IgnorePointer.ignoring`
/// (tappable). Both live at the root of the button's subtree.
double _opacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find
          .descendant(
            of: find.byType(FollowHeartButton),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    )
    .opacity;

bool _isIgnoring(WidgetTester tester) => tester
    .widget<IgnorePointer>(
      find
          .descendant(
            of: find.byType(FollowHeartButton),
            matching: find.byType(IgnorePointer),
          )
          .first,
    )
    .ignoring;

void main() {
  testWidgets('not following + row not hovered → hidden and non-interactive', (
    tester,
  ) async {
    await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

    expect(_opacity(tester), 0);
    expect(_isIgnoring(tester), isTrue);
  });

  testWidgets('not following + row hovered → shown and interactive', (
    tester,
  ) async {
    await _pump(tester, isInitiallyFollowing: false, isRowHovered: true);

    expect(_opacity(tester), 1);
    expect(_isIgnoring(tester), isFalse);
  });

  testWidgets('following → shown and interactive regardless of hover', (
    tester,
  ) async {
    await _pump(tester, isInitiallyFollowing: true, isRowHovered: false);

    expect(_opacity(tester), 1);
    expect(_isIgnoring(tester), isFalse);
  });

  testWidgets('the server wins once it has caught up', (tester) async {
    // The heart used to seed its optimistic value once and never let go: an
    // unfollow performed on another screen left this one pink for the life of
    // the page. Re-pumping with a changed seed is what a live standings frame
    // does, and the button has to hand the row back.
    await _pump(tester, isInitiallyFollowing: true, isRowHovered: true);

    expect(_opacity(tester), 1);

    await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

    expect(_opacity(tester), 0);
  });
}
