import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/appeal_page.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _caseId = 1531;

User _lockedUser({int? caseId = _caseId}) => User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12, 21, 40),
    caseId: caseId,
  ),
);

User _unlockedUser() =>
    const User(id: 7, email: 'a@example.com', nickname: 'winged004');

/// Nothing filed yet, and nothing in the way.
AppealState _canAppeal() => AppealState(
  originalCaseId: _caseId,
  canAppeal: true,
  minStatementChars: 40,
  appealDeadline: DateTime(2026, 6, 26, 21, 40),
);

AppealState _blocked(AppealBlockReason reason) => AppealState(
  originalCaseId: _caseId,
  canAppeal: false,
  blockedBy: reason,
  minStatementChars: 40,
);

AppealState _inReview() => AppealState(
  originalCaseId: _caseId,
  // Filing flips this to false with ALREADY_APPEALED; the screen must read the
  // filed appeal, not the refusal.
  canAppeal: false,
  blockedBy: AppealBlockReason.alreadyAppealed,
  minStatementChars: 40,
  appealCaseId: 1600,
  appealStatus: TribunalCaseStatus.open,
  appealFiledAt: DateTime(2026, 6, 13, 14, 2),
  appealVotesIn: 3,
  appealVotesNeeded: 5,
  appealClosesAt: DateTime(2026, 6, 16, 14, 2),
);

AppealState _decided(Verdict outcome) => AppealState(
  originalCaseId: _caseId,
  canAppeal: false,
  blockedBy: AppealBlockReason.alreadyAppealed,
  minStatementChars: 40,
  appealCaseId: 1600,
  appealStatus: TribunalCaseStatus.resolved,
  appealFiledAt: DateTime(2026, 6, 13, 14, 2),
  appealOutcome: outcome,
  overturnedAt: outcome == Verdict.notGuilty
      ? DateTime(2026, 6, 16, 9, 12)
      : null,
);

/// Only `submitAppeal` is reached: every read the page makes is overridden at
/// its own provider, so anything else touching the wire is a miswiring and
/// [noSuchMethod] says so rather than quietly returning null.
class _AppealingRepository implements TribunalRepository {
  final filed = <({int caseId, String statement})>[];

  @override
  Future<AppealState> submitAppeal({
    required int caseId,
    required String statement,
  }) async {
    filed.add((caseId: caseId, statement: statement));

    return _inReview();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// The case being appealed, as the archive has it.
TribunalResolvedCase _original() => TribunalResolvedCase(
  id: _caseId,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 12, 21, 40),
  verdict: .guilty,
  penaltySummary: '',
  agree: 4,
  total: 5,
  panel: const [],
);

/// The appeal's own case in the archive: the fresh panel, every vote public.
TribunalResolvedCase _freshPanel({
  required Verdict verdict,
  required int agree,
  required int total,
  List<TribunalPanelist> panel = const [],
}) => TribunalResolvedCase(
  id: 1600,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 16, 9, 12),
  verdict: verdict,
  penaltySummary: '',
  agree: agree,
  total: total,
  panel: panel,
  appealOfCaseId: _caseId,
);

Future<void> _pump(
  WidgetTester tester, {
  required User user,
  AppealState? state,
  Object? error,
  AppealState? mine,
  TribunalResolvedCase? freshPanel,
  TribunalRepository? repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        appealStateProvider(_caseId).overrideWith(
          (ref) => error != null
              ? Future<AppealState>.error(error)
              : Future.value(state ?? _canAppeal()),
        ),
        // The fallback the page falls back to when no lock names a case — which
        // is exactly the state a WON appeal leaves the player in.
        myAppealProvider.overrideWith((ref) => Future.value(mine)),
        archivedCaseProvider(
          _caseId,
        ).overrideWith((ref) => Future.value(_original())),
        if (freshPanel != null)
          archivedCaseProvider(
            freshPanel.id,
          ).overrideWith((ref) => Future.value(freshPanel)),
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            const WalletBalance(
              availableUsd: 69.5,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        ),
        ?switch (repository) {
          final fake? => tribunalRepositoryProvider.overrideWithValue(fake),
          null => null,
        },
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const AppealPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The kit renders a disabled [GoldButton] as a dimmed [Opacity] over a
/// [GestureDetector] with no handler; `onPressed` itself is private.
bool _isEnabled(WidgetTester tester, String label) {
  final gesture = tester.widget<GestureDetector>(
    find
        .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
        .first,
  );

  return gesture.onTap != null;
}

Future<void> _writeStatement(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pumpAndSettle();
}

Future<void> _tickConfirm(WidgetTester tester) async {
  await tester.tap(
    find.textContaining('this is the one appeal this case gets'),
  );
  await tester.pumpAndSettle();
}

void main() {
  const submit = 'Send to a fresh panel →';
  const longEnough =
      'The flagged games followed my prepared King’s Gambit lines exactly.';

  group('the form', () {
    testWidgets('is offered when the case can still be appealed', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(find.text('Your appeal — case #1531'), findsOneWidget);
      expect(find.text(submit), findsOneWidget);
    });

    /// Both conditions, and the reason the button is waiting — never a disabled
    /// control with nothing said about it.
    testWidgets('stays disabled until the statement is long enough', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(_isEnabled(tester, submit), isFalse);
      expect(
        find.text('Write at least a few sentences first.'),
        findsOneWidget,
      );

      await _writeStatement(tester, 'wasn’t me');

      expect(_isEnabled(tester, submit), isFalse);
    });

    testWidgets('stays disabled until the checkbox is ticked', (tester) async {
      await _pump(tester, user: _lockedUser());
      await _writeStatement(tester, longEnough);

      expect(_isEnabled(tester, submit), isFalse);
      expect(find.text('Confirm the checkbox to send.'), findsOneWidget);
    });

    testWidgets('sends once both conditions are met', (tester) async {
      await _pump(tester, user: _lockedUser());
      await _writeStatement(tester, longEnough);
      await _tickConfirm(tester);

      expect(_isEnabled(tester, submit), isTrue);
    });

    /// The minimum is a backend knob. A form demanding a different number than
    /// the server enforces refuses people for no stated reason.
    testWidgets('counts against the minimum the server sent', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _canAppeal().copyWith(minStatementChars: 120),
      );

      expect(find.textContaining('/ 120 characters minimum'), findsOneWidget);

      await _writeStatement(tester, longEnough);

      expect(_isEnabled(tester, submit), isFalse);
    });

    /// Which case, and how it was decided, on the one form that answers it —
    /// in the verdict's colour, like the mockup's chip.
    testWidgets('names the case it answers and how it was decided', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      final chip = find.text('Computer help in rated games · 4 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.red);
    });

    /// Filing is the one thing on the page that cannot be taken back, and no
    /// test ever pressed the button.
    testWidgets('a tap files the statement against the case', (tester) async {
      final repository = _AppealingRepository();

      await _pump(tester, user: _lockedUser(), repository: repository);

      await tester.enterText(find.byKey(E2eKeys.appealStatement), longEnough);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(E2eKeys.appealConfirm));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(E2eKeys.appealSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(E2eKeys.appealSubmit));
      await tester.pumpAndSettle();

      expect(repository.filed, [(caseId: _caseId, statement: longEnough)]);
    });

    /// The mockup offers a dropzone for PGN, video and PDF. None of it has a
    /// store, a size limit or a scanner behind it, so the affordance is dropped
    /// and the copy says so instead of implying otherwise.
    testWidgets('offers no attachments and says why', (tester) async {
      await _pump(tester, user: _lockedUser());

      expect(find.textContaining('Text only'), findsOneWidget);
      expect(find.textContaining('Drop files'), findsNothing);
    });
  });

  group('in review', () {
    testWidgets('shows the timeline with blind vote counts', (tester) async {
      await _pump(tester, user: _lockedUser(), state: _inReview());

      expect(find.text('Your appeal is in review'), findsOneWidget);
      expect(find.text('3 of 5 votes sealed'), findsOneWidget);
      // Blind: the counts, never who voted which way.
      expect(find.textContaining('NOT GUILTY'), findsNothing);
    });

    /// The statement comes back from the server, so it survives a reload —
    /// and this pump is exactly that: a fresh container that filed nothing.
    testWidgets('quotes the statement the server holds', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(statement: longEnough),
      );

      expect(find.text('“$longEnough”'), findsOneWidget);
      expect(find.textContaining('mirrored back'), findsNothing);
    });

    testWidgets('lays out both outcomes and what each does with the money', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(clawedBack: 17),
      );

      expect(find.text('The two outcomes'), findsOneWidget);
      expect(
        find.textContaining(r'$17.00 back in your balance'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          r'the $17.00 the case took stays with your opponent',
        ),
        findsOneWidget,
      );
    });

    /// Nothing is frozen while the panel reads: what is the player's is
    /// withdrawable, and what the case took is already with the opponent.
    testWidgets('shows the money meanwhile, and freezes none of it', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(clawedBack: 17),
      );

      expect(find.text('Meanwhile, your money'), findsOneWidget);
      expect(find.text(r'$69.50'), findsOneWidget);
      expect(find.text(r'$17.00'), findsOneWidget);
      expect(
        find.textContaining(RegExp('frozen', caseSensitive: false)),
        findsNothing,
      );
    });

    /// A split fresh panel hands the appeal to staff. The timeline used to keep
    /// saying the panel was voting and the decision was "expected by" a date
    /// that no longer applied.
    testWidgets('an escalated appeal says the panel split and staff decide', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(appealStatus: TribunalCaseStatus.escalated),
      );

      expect(find.text('Panel split — sent to staff'), findsOneWidget);
      expect(find.text('Fresh panel is reviewing'), findsNothing);
      expect(find.text('staff are deciding now'), findsOneWidget);
      expect(find.textContaining('expected by'), findsNothing);
    });

    /// Filing flips `canAppeal` to false with ALREADY_APPEALED. Reading that as
    /// a refusal would answer "where is my appeal?" with "you may not appeal".
    testWidgets('a filed appeal outranks the refusal that filing caused', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), state: _inReview());

      expect(find.text('You can’t appeal this case'), findsNothing);
      expect(find.text(submit), findsNothing);
    });
  });

  group('the decision', () {
    testWidgets('an upheld appeal says what was restored', (tester) async {
      // No lock at all: winning removed it. The case id therefore cannot come
      // from the lock, and the server's "your latest appeal" is what keeps the
      // decision readable — which is the point of the whole route being
      // reachable after the lock is lifted.
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
      );

      expect(find.text('The panel agreed with you'), findsOneWidget);
      expect(find.textContaining('unlocked'), findsWidgets);
    });

    testWidgets('a rejected appeal says the verdict stands and is final', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), state: _decided(Verdict.guilty));

      expect(find.text('Your appeal was not upheld'), findsOneWidget);
      expect(find.textContaining('one appeal'), findsWidgets);
    });
  });

  group('the fresh panel', () {
    /// The chip said "Confirmed 4 of 5" either way — on an appeal that WON,
    /// "confirmed" reads as the verdict being confirmed.
    testWidgets('an upheld appeal reads Not guilty, in green', (tester) async {
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
        freshPanel: _freshPanel(verdict: .notGuilty, agree: 4, total: 5),
      );

      final chip = find.text('Not guilty · 4 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.green);
      expect(find.textContaining('Confirmed'), findsNothing);
    });

    testWidgets('a rejected appeal reads Verdict stands, in red', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _decided(Verdict.guilty),
        freshPanel: _freshPanel(verdict: .guilty, agree: 5, total: 5),
      );

      final chip = find.text('Verdict stands · 5 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.red);
    });

    testWidgets('a reviewer who stood aside reads as abstained', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
        freshPanel: _freshPanel(
          verdict: .notGuilty,
          agree: 4,
          total: 5,
          panel: const [
            TribunalPanelist(
              nickname: 'endgame_owl',
              accuracyPct: 88,
              vote: .abstain,
              rationale: 'I played the appellant in a club match.',
            ),
          ],
        ),
      );

      expect(find.text('ABSTAINED'), findsOneWidget);
      expect(find.text('NOT GUILTY'), findsNothing);
    });
  });

  group('when there is nothing to appeal', () {
    for (final (reason, fragment) in const [
      (AppealBlockReason.notResolved, 'hasn’t decided yet'),
      (AppealBlockReason.notGuiltyVerdict, 'cleared you'),
      (AppealBlockReason.windowClosed, 'window on this case has closed'),
      (AppealBlockReason.alreadyAppealed, 'already been appealed'),
      (AppealBlockReason.isAnAppeal, 'IS an appeal'),
      (AppealBlockReason.notTheAccused, 'isn’t yours'),
    ]) {
      testWidgets('$reason is explained rather than shown as a form', (
        tester,
      ) async {
        await _pump(tester, user: _lockedUser(), state: _blocked(reason));

        expect(find.text(submit), findsNothing);
        expect(find.textContaining(fragment), findsOneWidget);
      });
    }

    /// An unlocked visitor with no filed appeal has no case to point at. The
    /// page says so rather than guessing at one.
    testWidgets('no lock and no filed appeal degrades honestly', (
      tester,
    ) async {
      await _pump(tester, user: _unlockedUser());

      expect(find.text('There’s no case to appeal'), findsOneWidget);
    });

    testWidgets('a lock with no case id degrades honestly', (tester) async {
      await _pump(tester, user: _lockedUser(caseId: null));

      expect(find.text('There’s no case to appeal'), findsOneWidget);
    });

    /// The shell still renders: somebody whose appeal will not load must still
    /// be told something.
    testWidgets('a failed load still renders the page', (tester) async {
      await _pump(tester, user: _lockedUser(), error: Exception('boom'));

      expect(find.text('Couldn’t load your appeal.'), findsOneWidget);
    });
  });
}
