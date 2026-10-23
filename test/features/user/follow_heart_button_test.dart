import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/follow_heart_button.dart';

Future<void> _pump(
  WidgetTester tester, {
  required bool isInitiallyFollowing,
  required bool isRowHovered,
  ProviderContainer? container,
}) async {
  final shell = TranslationProvider(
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
  );

  await tester.pumpWidget(
    container == null
        ? ProviderScope(child: shell)
        : UncontrolledProviderScope(container: container, child: shell),
  );

  await tester.pump();
}

/// Attaches a mouse to the host — what a tablet in a keyboard case does, and
/// the only thing that turns `MouseTracker.mouseIsConnected` on in a test. The
/// pointer is parked away from the button so it hovers nothing.
Future<void> _attachMouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: .mouse);

  await mouse.addPointer(location: const Offset(400, 300));

  addTearDown(mouse.removePointer);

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
  // The hide is a hover affordance, so these cases only exist where a pointer
  // can hover. The desktop platforms are the hosts taken at their word; the
  // test platform is Android, which is why the variant is not optional.
  group('where the host hovers', () {
    testWidgets(
      'not following + row not hovered → hidden and non-interactive',
      (tester) async {
        await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

        expect(_opacity(tester), 0);
        expect(_isIgnoring(tester), isTrue);
      },
      variant: TargetPlatformVariant.desktop(),
    );

    testWidgets(
      'not following + row hovered → shown and interactive',
      (tester) async {
        await _pump(tester, isInitiallyFollowing: false, isRowHovered: true);

        expect(_opacity(tester), 1);
        expect(_isIgnoring(tester), isFalse);
      },
      variant: TargetPlatformVariant.desktop(),
    );

    testWidgets(
      'following → shown and interactive regardless of hover',
      (tester) async {
        await _pump(tester, isInitiallyFollowing: true, isRowHovered: false);

        expect(_opacity(tester), 1);
        expect(_isIgnoring(tester), isFalse);
      },
      variant: TargetPlatformVariant.desktop(),
    );

    testWidgets(
      'the server wins once it has caught up',
      (tester) async {
        // The heart used to seed its optimistic value once and never let go: an
        // unfollow performed on another screen left this one pink for the life
        // of the page. Re-pumping with a changed seed is what a live standings
        // frame does, and the button has to hand the row back.
        await _pump(tester, isInitiallyFollowing: true, isRowHovered: true);

        expect(_opacity(tester), 1);

        await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

        expect(_opacity(tester), 0);
      },
      variant: TargetPlatformVariant.desktop(),
    );
  });

  group('where the host cannot hover', () {
    // The default test platform is Android and no mouse is ever attached: a
    // tablet in landscape, wide enough for the players table.

    testWidgets('an unfollowed heart is shown and interactive unhovered', (
      tester,
    ) async {
      // Hover never arrives on touch, so a hover-only reveal left the heart at
      // opacity 0 behind an IgnorePointer and following was unreachable from
      // the leaderboard (EG-127).
      await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

      expect(_opacity(tester), 1);
      expect(_isIgnoring(tester), isFalse);
    });

    testWidgets('a tap on it follows the player', (tester) async {
      final actions = _RecordingFollowActions();

      final container = ProviderContainer(
        overrides: [followActionsProvider.overrideWith(() => actions)],
      );

      addTearDown(container.dispose);

      await _pump(
        tester,
        isInitiallyFollowing: false,
        isRowHovered: false,
        container: container,
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      expect(actions.followed, [7]);
    });

    testWidgets('attaching a mouse hands the reveal back to hover', (
      tester,
    ) async {
      await _pump(tester, isInitiallyFollowing: false, isRowHovered: false);

      await _attachMouse(tester);

      expect(_opacity(tester), 0);
      expect(_isIgnoring(tester), isTrue);
    });
  });
}

/// Records follows instead of calling the API — the proof that the tap reached
/// the button rather than being swallowed by the reveal gate's [IgnorePointer].
class _RecordingFollowActions extends FollowActions {
  final followed = <int>[];

  @override
  Future<void> follow(int userId) async {
    followed.add(userId);
  }
}
