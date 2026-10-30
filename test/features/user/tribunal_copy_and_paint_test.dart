import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/widgets/dashed_border.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

/// The mockup's remaining literal differences (EG-674).
///
/// Two of them are about what a candidate is told before they spend their one
/// attempt a week: what counts as passing the calibration test, and that the
/// bond can be kept. One is about order — the mockup leads an expanded verdict
/// with why the case was opened and puts the sanction after. Two are paint.
const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

TribunalResolvedCase _resolved() => TribunalResolvedCase(
  id: 1531,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 16),
  verdict: .guilty,
  penaltySummary: '−40 reputation · permanent lock',
  evidence: 'Average engine match 96% across 4 recent rated games',
  agree: 5,
  total: 5,
  panel: const [],
);

Future<void> _pump(
  WidgetTester tester, {
  required TribunalModeratorStatus status,
  List<TribunalCase> openCases = const [],
  List<TribunalResolvedCase> archive = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => openCases),
        verdictArchiveProvider.overrideWith(() => _StubArchive(archive)),
        moderatorStatusProvider.overrideWith((ref) async => status),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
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
  testWidgets('the checklist says what passing the calibration test is', (
    tester,
  ) async {
    await _pump(tester, status: demoEligibleNonModerator);

    // The server's own figures (6 of 8), not the mockup's "≥85% of 20": the
    // published number rides the DTO, as the bond and the accuracy floor do.
    expect(
      find.textContaining('agree with 6 of 8 solved cases'),
      findsOneWidget,
    );
  });

  testWidgets('the pass mark moves with the config, not with the copy', (
    tester,
  ) async {
    await _pump(
      tester,
      status: demoEligibleNonModerator.copyWith(
        eligibility: demoEligibleNonModerator.eligibility.copyWith(
          calibrationPassMark: 9,
          calibrationQuestions: 10,
        ),
      ),
    );

    expect(
      find.textContaining('agree with 9 of 10 solved cases'),
      findsOneWidget,
    );
  });

  testWidgets('the bond requirement says the bond can be kept', (tester) async {
    await _pump(tester, status: demoEligibleNonModerator);

    expect(
      find.textContaining('refundable, slashed for careless voting'),
      findsOneWidget,
    );
  });

  testWidgets('an expanded verdict leads with the case, not the sanction', (
    tester,
  ) async {
    await _pump(tester, status: demoModeratorStatus, archive: [_resolved()]);

    final evidence = tester.getTopLeft(
      find.textContaining('Average engine match 96%'),
    );

    final outcome = tester.getTopLeft(find.textContaining('−40 reputation'));

    expect(
      evidence.dy,
      lessThan(outcome.dy),
      reason: 'the mockup leads the body with why the case was opened',
    );
  });

  testWidgets('the vote bar is the amber ramp, not a flat fill', (
    tester,
  ) async {
    await _pump(
      tester,
      status: demoModeratorStatus,
      openCases: demoOpenCases().take(1).toList(),
    );

    final bar = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((w) => w.decoration);

    expect(
      bar.whereType<BoxDecoration>().any((d) => d.gradient == amberBarGradient),
      isTrue,
      reason: 'the mockup fills the vote bar with a 90° amber gradient',
    );
  });

  testWidgets('the vote box is drawn with the mockup\'s dashed edge', (
    tester,
  ) async {
    await _pump(
      tester,
      status: demoModeratorStatus,
      openCases: [
        demoOpenCases().first.copyWith(canReview: true, hasVoted: false),
      ],
    );

    final review = find.text('Review case');

    await tester.ensureVisible(review.first);
    await tester.tap(review.first);
    await tester.pumpAndSettle();

    expect(find.byType(DashedBorder), findsOneWidget);
  });
}

class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
