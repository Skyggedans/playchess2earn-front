import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_unlock_panel.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/analysis_credits_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';

final _t = AppLocale.en.buildSync().analysis.unlock;

AnalysisUnlock _state({
  bool isUnlocked = false,
  int questionsLeft = 0,
  int credits = 1,
}) => AnalysisUnlock(
  isUnlocked: isUnlocked,
  questionsLeft: questionsLeft,
  creditBalance: credits,
  questionsPerCredit: 10,
);

/// The server's side of one round's unlock, as the test sets it up.
class _FakeAnalysis implements AnalysisRepository {
  _FakeAnalysis(this.state);

  AnalysisUnlock state;
  int spends = 0;
  AnalysisUnlockRefusal? refusal;

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) =>
      throw UnimplementedError();

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async => const GameNarrative(status: .locked, reason: .unlock);

  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async => state;

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) async {
    spends += 1;

    if (refusal case final refusal?) throw AnalysisUnlockException(refusal);

    // An unlock and ten more questions leave the same: ten, a credit less.
    state = _state(
      isUnlocked: true,
      questionsLeft: 10,
      credits: state.creditBalance - 1,
    );

    return state;
  }
}

Future<_FakeAnalysis> _pump(
  WidgetTester tester, {
  required AnalysisUnlock state,
  bool isSignedIn = true,
  VoidCallback? onSignIn,
}) async {
  final analysis = _FakeAnalysis(state);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => isSignedIn ? const User(id: 1, nickname: 'me') : null,
        ),
        analysisRepositoryProvider('g1').overrideWithValue(analysis),
        analysisCreditsProvider.overrideWith(
          (ref) async => const AnalysisCredits(
            balance: 0,
            questionsPerCredit: 10,
            packs: [],
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: AnalysisUnlockPanel(
              gameId: 'g1',
              round: 1,
              onSignIn: onSignIn,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return analysis;
}

void main() {
  testWidgets('a locked round offers the unlock for a credit and says how '
      'many the player has', (tester) async {
    final analysis = await _pump(tester, state: _state(credits: 2));

    expect(find.text(_t.unlock), findsOneWidget);
    expect(find.text(_t.youHave(n: 2)), findsOneWidget);
    expect(find.text(_t.pitch(n: 10)), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.analysisUnlockSpend));
    await tester.pumpAndSettle();

    expect(analysis.spends, 1);
    expect(find.text(_t.questionsLeft(n: 10)), findsOneWidget);
    expect(find.text(_t.youHave(n: 1)), findsOneWidget);
    expect(find.byKey(E2eKeys.analysisUnlockSpend), findsNothing);
  });

  testWidgets('with no credit, a locked round offers the packs instead', (
    tester,
  ) async {
    await _pump(tester, state: _state(credits: 0));

    expect(find.text(_t.youHave(n: 0)), findsOneWidget);
    expect(find.byKey(E2eKeys.analysisUnlockBuy), findsOneWidget);
    expect(find.byKey(E2eKeys.analysisUnlockSpend), findsNothing);

    await tester.tap(find.byKey(E2eKeys.analysisUnlockBuy));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.analysisCredits), findsOneWidget);
  });

  testWidgets('an unlocked round with questions left only says how many', (
    tester,
  ) async {
    await _pump(tester, state: _state(isUnlocked: true, questionsLeft: 7));

    expect(find.text(_t.questionsLeft(n: 7)), findsOneWidget);
    expect(find.byKey(E2eKeys.analysisUnlockSpend), findsNothing);
    expect(find.byKey(E2eKeys.analysisUnlockBuy), findsNothing);
  });

  testWidgets('an unlocked round with every question used offers ten more '
      'for a credit', (tester) async {
    final analysis = await _pump(
      tester,
      state: _state(isUnlocked: true, credits: 3),
    );

    expect(find.text(_t.moreQuestions(n: 10)), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.analysisUnlockSpend));
    await tester.pumpAndSettle();

    expect(analysis.spends, 1);
    expect(find.text(_t.questionsLeft(n: 10)), findsOneWidget);
  });

  testWidgets('a refused spend says why and spends nothing', (tester) async {
    final analysis = await _pump(tester, state: _state(credits: 1));

    analysis.refusal = .analysisNotReady;

    await tester.tap(find.byKey(E2eKeys.analysisUnlockSpend));
    await tester.pumpAndSettle();

    expect(find.text(_t.analysisNotReady), findsOneWidget);
    expect(find.text(_t.youHave(n: 1)), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in, and nothing is asked of the '
      'server', (tester) async {
    var signIns = 0;

    await _pump(
      tester,
      state: _state(),
      isSignedIn: false,
      onSignIn: () => signIns += 1,
    );

    expect(find.text(_t.signIn), findsOneWidget);

    await tester.tap(find.text(_t.signInAction));

    expect(signIns, 1);
    expect(find.byKey(E2eKeys.analysisUnlockSpend), findsNothing);
  });
}
