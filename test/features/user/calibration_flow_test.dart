import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/calibration_sheet.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

/// One submitted paper, as the repository boundary receives it.
typedef _SubmitCall = ({int sessionId, Map<int, VoteChoice> answers});

/// Stubs only the repository. The real use cases, the real actions notifier and
/// the real sheet all still run, so a miswiring anywhere between the button and
/// the wire shows up in [submits].
class _RecordingTribunalRepository implements TribunalRepository {
  _RecordingTribunalRepository({
    this.session,
    this.startFailure,
    this.bondFailure,
    this.submitFailure,
  });

  final CalibrationSession? session;
  final Object? startFailure;
  final Object? bondFailure;
  final Object? submitFailure;

  final List<_SubmitCall> submits = [];
  var startCalls = 0;
  var bondPosts = 0;
  var retires = 0;

  @override
  Future<CalibrationSession> startCalibration() async {
    startCalls += 1;

    if (startFailure != null) throw startFailure!;

    return session!;
  }

  @override
  Future<CalibrationResult> submitCalibration({
    required int sessionId,
    required Map<int, VoteChoice> answers,
  }) async {
    submits.add((sessionId: sessionId, answers: answers));

    if (submitFailure != null) throw submitFailure!;

    final score = answers.values.where((v) => v == VoteChoice.guilty).length;

    return CalibrationResult(
      sessionId: sessionId,
      score: score,
      questionsAsked: answers.length,
      passMark: answers.length,
      passed: score == answers.length,
    );
  }

  @override
  Future<ModeratorBond> postBond() async {
    bondPosts += 1;

    if (bondFailure != null) throw bondFailure!;

    return demoHeldBond;
  }

  @override
  Future<ModeratorBond> retireAsModerator() async {
    retires += 1;

    return demoHeldBond;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

CalibrationSession _session({int questions = 2}) => CalibrationSession(
  sessionId: 7,
  expiresAt: DateTime.now().add(const Duration(minutes: 30)),
  passMark: questions,
  questions: List.generate(
    questions,
    (index) => CalibrationQuestion(
      position: index + 1,
      caseId: 100 + index,
      type: .engineAssistance,
      title: 'Engine assistance',
      evidence: 'Evidence for case ${index + 1}',
    ),
  ),
);

Future<_RecordingTribunalRepository> _pumpRail(
  WidgetTester tester, {
  required TribunalModeratorStatus status,
  CalibrationSession? session,
  Object? startFailure,
  Object? bondFailure,
  Object? submitFailure,
}) async {
  final repository = _RecordingTribunalRepository(
    session: session ?? _session(),
    startFailure: startFailure,
    bondFailure: bondFailure,
    submitFailure: submitFailure,
  );

  await tester.binding.setSurfaceSize(const Size(600, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => const []),
        // Empty on purpose: the archive behind the sheet also renders
        // "Guilty", and a finder that matched both would be testing the wrong
        // widget.
        verdictArchiveProvider.overrideWith(() => _StubArchive(const [])),
        moderatorStatusProvider.overrideWith((ref) async => status),
        tribunalRepositoryProvider.overrideWith((ref) => repository),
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

  return repository;
}

void main() {
  testWidgets('the checklist counts all five requirements, not three', (
    tester,
  ) async {
    await _pumpRail(tester, status: demoReadyNonModerator);

    expect(find.text('5/5 requirements'), findsOneWidget);
    // The line now carries the half that stings as well, as the mockup does
    // (EG-674) — the figure still rides the DTO.
    expect(
      find.text(
        'Good-faith bond of \$20 — returned when you retire, kept if your accuracy is too low',
      ),
      findsOneWidget,
    );
  });

  // The button used to say "Take the calibration test" and grant the role
  // outright. It now always says what pressing it does.
  testWidgets('with everything done the button offers the role itself', (
    tester,
  ) async {
    await _pumpRail(tester, status: demoReadyNonModerator);

    expect(find.text('Take the calibration test →'), findsNothing);
    // The card title and the button label are both "Become a moderator".
    expect(find.text('Become a moderator'), findsNWidgets(2));
  });

  testWidgets('with the calibration passed but no bond, it asks for the bond', (
    tester,
  ) async {
    final repository = await _pumpRail(
      tester,
      status: const TribunalModeratorStatus(
        isModerator: false,
        eligibility: TribunalEligibility(
          reputationHave: 92,
          reputationNeed: 90,
          gamesHave: 4101,
          gamesNeed: 500,
          accountAgeMonthsHave: 60,
          accountAgeMonthsNeed: 6,
          calibrationPassed: true,
          calibrationPassMark: 6,
          calibrationQuestions: 8,
          bondRequiredUsd: 20,
          meetsBaseline: true,
          meetsAll: false,
        ),
        bond: demoUnpostedBond,
      ),
    );

    await tester.tap(find.text('Post the \$20 bond'));
    await tester.pumpAndSettle();

    expect(repository.bondPosts, 1);
  });

  testWidgets('a candidate short of the earned axes is told so, and nothing '
      'is offered to press', (tester) async {
    final repository = await _pumpRail(
      tester,
      status: const TribunalModeratorStatus(
        isModerator: false,
        eligibility: TribunalEligibility(
          reputationHave: 40,
          reputationNeed: 90,
          gamesHave: 10,
          gamesNeed: 500,
          accountAgeMonthsHave: 1,
          accountAgeMonthsNeed: 6,
          bondRequiredUsd: 20,
          meetsAll: false,
        ),
        bond: demoUnpostedBond,
      ),
    );

    expect(find.text('Not eligible yet'), findsOneWidget);
    expect(repository.startCalls, 0);
  });

  testWidgets('opening the test shows a case without its verdict', (
    tester,
  ) async {
    await _pumpRail(tester, status: demoEligibleNonModerator);

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    expect(find.byType(CalibrationSheet), findsOneWidget);
    expect(find.text('Case 1 of 2'), findsOneWidget);
    expect(find.text('Evidence for case 1'), findsOneWidget);
    // The three answers, and no hint of which is right.
    expect(find.text('Guilty'), findsOneWidget);
    expect(find.text('Not guilty'), findsOneWidget);
  });

  testWidgets('the paper is submitted once, with every answer', (tester) async {
    final repository = await _pumpRail(
      tester,
      status: demoEligibleNonModerator,
    );

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(repository.submits, hasLength(1));
    expect(repository.submits.single.sessionId, 7);
    expect(repository.submits.single.answers, {
      1: VoteChoice.guilty,
      2: VoteChoice.guilty,
    });
    expect(find.textContaining('You passed'), findsOneWidget);
  });

  // The sheet used to have a `try/finally` with no `catch`: the failure
  // escaped as an unhandled async error and the candidate was returned to the
  // last question with no idea their paper had not been recorded.
  testWidgets('a paper that could not be sent says so, and keeps the answers', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      status: demoEligibleNonModerator,
      submitFailure: Exception('offline'),
    );

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't send your answers"), findsOneWidget);
    // Still on the paper, with the count intact — nothing was thrown away.
    expect(find.text('2 of 2 answered'), findsOneWidget);
  });

  // The one failure where retrying cannot help, so it must not say "try again".
  testWidgets('a sitting closed underneath the candidate does not offer a '
      'retry', (tester) async {
    await _pumpRail(
      tester,
      status: demoEligibleNonModerator,
      submitFailure: const CalibrationSittingClosedException(),
    );

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guilty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(find.textContaining('This sitting has closed'), findsOneWidget);
    expect(find.textContaining("Couldn't send"), findsNothing);
  });

  testWidgets('a half-answered paper cannot be submitted', (tester) async {
    final repository = await _pumpRail(
      tester,
      status: demoEligibleNonModerator,
    );

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(repository.submits, isEmpty);
  });

  // Transient and nothing is spent: "not yet" has to read differently from
  // "not you".
  testWidgets('no decided cases says try again later, not you cannot', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      status: demoEligibleNonModerator,
      startFailure: const CalibrationNoCasesException(),
    );

    await tester.tap(find.text('Take the calibration test →'));
    await tester.pumpAndSettle();

    expect(find.byType(CalibrationSheet), findsNothing);
    expect(find.textContaining('Not enough decided cases'), findsOneWidget);
  });

  testWidgets('an empty wallet says so rather than blaming the test', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      status: const TribunalModeratorStatus(
        isModerator: false,
        eligibility: TribunalEligibility(
          reputationHave: 92,
          reputationNeed: 90,
          gamesHave: 4101,
          gamesNeed: 500,
          accountAgeMonthsHave: 60,
          accountAgeMonthsNeed: 6,
          calibrationPassed: true,
          calibrationPassMark: 6,
          calibrationQuestions: 8,
          bondRequiredUsd: 20,
          meetsBaseline: true,
          meetsAll: false,
        ),
        bond: demoUnpostedBond,
      ),
      bondFailure: const BondInsufficientFundsException(),
    );

    await tester.tap(find.text('Post the \$20 bond'));
    await tester.pumpAndSettle();

    expect(find.text("Your balance doesn't cover the bond."), findsOneWidget);
  });

  testWidgets('an active moderator can retire and settle the bond', (
    tester,
  ) async {
    final repository = await _pumpRail(tester, status: demoModeratorStatus);

    expect(find.text('Good-faith bond'), findsOneWidget);
    expect(find.text('\$20 held'), findsOneWidget);

    await tester.tap(find.text('Retire and settle the bond'));
    await tester.pumpAndSettle();

    expect(repository.retires, 1);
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
