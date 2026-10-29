import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

Future<void> _pump(
  WidgetTester tester, {
  required User? currentUser,
  required List<TribunalCase> openCases,
  required TribunalModeratorStatus moderatorStatus,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => currentUser),
        openCasesProvider.overrideWith((ref) async => openCases),
        verdictArchiveProvider.overrideWith(
          () => _StubArchive(demoVerdictArchive),
        ),
        moderatorStatusProvider.overrideWith((ref) async => moderatorStatus),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              // Narrow -> single-column so the rail stacks and scrolls into view.
              child: SizedBox(width: 420, child: TribunalTab()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'renders steps, open cases, archive, and the become-moderator rail',
    (tester) async {
      await _pump(
        tester,
        currentUser: _user,
        openCases: demoOpenCases(),
        moderatorStatus: demoEligibleNonModerator,
      );

      expect(find.text('How community moderation works'), findsOneWidget);
      expect(find.text('Verdict archive — public consensus'), findsOneWidget);
      expect(find.text('Sandbagging'), findsOneWidget); // an open case
      // Non-moderator sees the locked message and can apply to become one.
      expect(
        find.text('Moderators only — evidence opens after verdict'),
        findsWidgets,
      );
      // The card title. The button beside it says what pressing it does, which
      // for a candidate who has earned the three axes is the calibration.
      expect(find.text('Become a moderator'), findsOneWidget);
      expect(find.text('Take the calibration test →'), findsOneWidget);
      expect(find.text('5/5 requirements'), findsNothing);
      expect(find.text('3/5 requirements'), findsOneWidget);
    },
  );

  testWidgets('a moderator sees the status card and can open a case vote box', (
    tester,
  ) async {
    final reviewable = TribunalCase(
      id: 99,
      type: .chatAbuse,
      title: 'Chat abuse',
      accusedMasked: 'x*****z',
      evidence: 'Chat transcript attached',
      votesIn: 2,
      votesNeeded: 5,
      closesAt: DateTime.now().add(const Duration(hours: 5)),
      canReview: true,
      hasVoted: false,
    );

    await _pump(
      tester,
      currentUser: _user,
      openCases: [reviewable],
      moderatorStatus: demoModeratorStatus,
    );

    expect(find.text('You are an active moderator'), findsOneWidget);
    expect(find.text('94%'), findsOneWidget); // the accuracy ring

    await tester.ensureVisible(find.text('Review case'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review case'));
    await tester.pumpAndSettle();

    expect(find.text('Seal my vote'), findsOneWidget);
    expect(find.textContaining('Does the evidence prove'), findsOneWidget);
  });

  testWidgets('a signed-out viewer is prompted to sign in to moderate', (
    tester,
  ) async {
    await _pump(
      tester,
      currentUser: null,
      openCases: demoOpenCases(),
      moderatorStatus: demoEligibleNonModerator,
    );

    expect(find.text('Sign in to become a moderator.'), findsOneWidget);
  });

  /// An abstention is neither verdict. It used to be drawn as NOT GUILTY in
  /// green — on the public record, under the reviewer's own name.
  testWidgets('an abstaining reviewer reads as abstained, not as not guilty', (
    tester,
  ) async {
    await _pump(
      tester,
      currentUser: _user,
      openCases: const [],
      moderatorStatus: demoEligibleNonModerator,
    );

    // The newest case opens expanded, and endgame_owl stood aside on it.
    expect(find.text('endgame_owl'), findsOneWidget);

    final vote = find.text('ABSTAINED');

    expect(vote, findsOneWidget);
    expect(tester.widget<Text>(vote).style?.color, Palette.inkDim);
  });

  /// A verdict a fresh panel overturned stays in the archive — with the
  /// overturn on it, or it reads as a verdict that stood.
  testWidgets('an overturned verdict says so in the archive', (tester) async {
    await _pump(
      tester,
      currentUser: _user,
      openCases: const [],
      moderatorStatus: demoEligibleNonModerator,
    );

    expect(find.text('Overturned on appeal'), findsOneWidget);
  });
}

/// One fixed page, so the paged notifier can be overridden with a known
/// answer and nothing asks for a second one (EG-657).
class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
